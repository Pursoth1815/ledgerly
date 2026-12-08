package com.pursoth.loopd

import android.content.Intent
import android.os.Bundle
import com.pursoth.loopd.background.BackgroundRuntime
import com.pursoth.loopd.background.EngineConnection
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.bridge.AppBackgroundHostApi
import com.pursoth.loopd.bridge.BackgroundHostApi
import com.pursoth.loopd.bridge.BackupApi
import com.pursoth.loopd.bridge.BackupApiImpl
import com.pursoth.loopd.bridge.ContactApi
import com.pursoth.loopd.bridge.ContactApiImpl
import com.pursoth.loopd.bridge.DeviceApi
import com.pursoth.loopd.bridge.DeviceApiImpl
import com.pursoth.loopd.bridge.FileApi
import com.pursoth.loopd.bridge.FileApiImpl
import com.pursoth.loopd.bridge.JourneyApi
import com.pursoth.loopd.bridge.JourneyApiImpl
import com.pursoth.loopd.bridge.KeyStoreApi
import com.pursoth.loopd.bridge.KeyStoreApiImpl
import com.pursoth.loopd.bridge.MailApi
import com.pursoth.loopd.bridge.MailApiImpl
import com.pursoth.loopd.bridge.MailEvents
import com.pursoth.loopd.bridge.NoticeApi
import com.pursoth.loopd.bridge.NoticeApiImpl
import com.pursoth.loopd.bridge.ShareApi
import com.pursoth.loopd.bridge.ShareApiImpl
import com.pursoth.loopd.bridge.SmsApi
import com.pursoth.loopd.bridge.SmsApiImpl
import com.pursoth.loopd.mail.MailReader
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var connection: EngineConnection? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Opened by the owner: this process is no longer only for background work.
        IdleExit.markScreenOpened()
        // Started again by Android, not by a notification: it was dealt with.
        if (savedInstanceState == null) {
            NoticeApiImpl.shared(applicationContext).onIntent(intent)
            JourneyApiImpl.shared(applicationContext).onIntent(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onStart() {
        super.onStart()
        // Bank emails: Dart connects the reader again when it is on (ADR 0018).
        MailReader.onScreen = true
    }

    override fun onStop() {
        // Let go of the bank email reader, so HiOS can close Loopd and SMS
        // still arrive (ADR 0007, ADR 0018).
        MailReader.onScreen = false
        MailReader.release()
        super.onStop()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        NoticeApiImpl.shared(applicationContext).onIntent(intent)
        JourneyApiImpl.shared(applicationContext).onIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        KeyStoreApi.setUp(messenger, KeyStoreApiImpl.shared(applicationContext))
        // Backups need this activity for the system folder picker.
        BackupApi.setUp(messenger, BackupApiImpl.shared(applicationContext).also { it.attach(this) })
        // App lock: the owner check and the private window (no recents preview, no screenshots).
        DeviceApi.setUp(messenger, DeviceApiImpl.shared(applicationContext).also { it.attach(this) })
        // SMS capture: the permission prompt needs this activity (ADR 0007).
        SmsApi.setUp(messenger, SmsApiImpl.shared(applicationContext).also { it.attach(this) })
        // Bank emails from mail notifications (ADR 0018); a reader in the personal build only.
        MailApi.setUp(messenger, MailApiImpl.shared(applicationContext).also { it.attach(this, MailEvents(messenger)) })
        // Payment notifications: so does theirs (ADR 0008).
        NoticeApi.setUp(messenger, NoticeApiImpl.shared(applicationContext).also { it.attach(this) })
        // Text shared from another app, and from Loopd.
        ShareApi.setUp(messenger, ShareApiImpl(this))
        // Lending: the system contact picker needs this activity.
        ContactApi.setUp(messenger, ContactApiImpl.shared(applicationContext).also { it.attach(this) })
        // Ticket files: the system file picker needs this activity (ADR 0010).
        FileApi.setUp(messenger, FileApiImpl.shared(applicationContext).also { it.attach(this) })
        // Journey notifications: Allow alarms opens Android's settings from here (ADR 0008).
        JourneyApi.setUp(messenger, JourneyApiImpl.shared(applicationContext).also { it.attach(this) })

        // The app's engine is a database writer: background jobs run in it
        // while it exists (ADR 0013).
        val runtime = BackgroundRuntime.get(applicationContext)
        val appConnection = EngineConnection("app", messenger)
        connection = appConnection
        BackgroundHostApi.setUp(
            messenger,
            AppBackgroundHostApi(runtime.gate, engineId(flutterEngine), appConnection, runtime.log),
        )
    }

    @Deprecated("The folder and contact pickers still report through it; FlutterActivity has no result API.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (BackupApiImpl.shared(applicationContext).onActivityResult(requestCode, resultCode, data)) return
        if (ContactApiImpl.shared(applicationContext).onActivityResult(requestCode, resultCode, data)) return
        if (FileApiImpl.shared(applicationContext).onActivityResult(requestCode, resultCode, data)) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (SmsApiImpl.shared(applicationContext).onPermissionResult(requestCode)) return
        if (NoticeApiImpl.shared(applicationContext).onPermissionResult(requestCode, grantResults)) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        SmsApiImpl.shared(applicationContext).attach(null)
        MailApiImpl.shared(applicationContext).attach(null, null)
        NoticeApiImpl.shared(applicationContext).attach(null)
        BackupApiImpl.shared(applicationContext).attach(null)
        DeviceApiImpl.shared(applicationContext).attach(null)
        ContactApiImpl.shared(applicationContext).attach(null)
        FileApiImpl.shared(applicationContext).attach(null)
        JourneyApiImpl.shared(applicationContext).attach(null)
        connection?.close()
        connection = null
        BackgroundRuntime.get(applicationContext).gate.releaseApp(engineId(flutterEngine))
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun engineId(engine: FlutterEngine): Long = System.identityHashCode(engine).toLong()
}
