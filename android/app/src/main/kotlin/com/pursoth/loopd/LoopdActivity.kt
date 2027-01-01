package com.pursoth.loopd

import android.content.Intent
import android.content.res.Resources
import android.os.Build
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
import com.pursoth.loopd.bridge.NoticeApi
import com.pursoth.loopd.bridge.NoticeApiImpl
import com.pursoth.loopd.bridge.PlaceApi
import com.pursoth.loopd.bridge.PlaceApiImpl
import com.pursoth.loopd.bridge.ShareApi
import com.pursoth.loopd.bridge.ShareApiImpl
import com.pursoth.loopd.bridge.SmsApi
import com.pursoth.loopd.bridge.SmsApiImpl
import com.pursoth.loopd.bridge.UsageApi
import com.pursoth.loopd.bridge.UsageApiImpl
import com.pursoth.loopd.bridge.VoiceApi
import com.pursoth.loopd.bridge.VoiceApiImpl
import com.pursoth.loopd.icon.FestivalIconWorker
import com.pursoth.loopd.icon.FestivalIcons
import com.pursoth.loopd.icon.LoopdIcon
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import java.time.LocalDate

class LoopdActivity : FlutterActivity() {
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
        FestivalIconWorker.schedule(applicationContext)
    }

    override fun onStart() {
        super.onStart()
        FestivalIcons.onScreen(applicationContext, true)
        // Android's own opening screen shows the icon that was tapped, so a
        // festival's is always right. On other days it is Loopd's logo, as
        // designed. Android keeps this for the next opening (ADR 0027).
        val everyday = FestivalIcons.on(LocalDate.now()) == LoopdIcon.EVERYDAY
        splashScreen.setSplashScreenTheme(if (everyday) R.style.LaunchThemeEveryday else Resources.ID_NULL)
    }

    override fun onStop() {
        super.onStop()
        FestivalIcons.onScreen(applicationContext, false)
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
        // Bank emails from Gmail, personal build only (ADR 0019).
        MailApi.setUp(messenger, MailApiImpl.shared(applicationContext))
        // Screen time: Usage access and app info open from here (ADR 0020).
        UsageApi.setUp(messenger, UsageApiImpl.shared(applicationContext).also { it.attach(this) })
        // Where did I park: the location prompt and the maps app open from here (ADR 0025).
        PlaceApi.setUp(messenger, PlaceApiImpl.shared(applicationContext).also { it.attach(this) })
        // Voice: the microphone prompt needs this activity.
        VoiceApi.setUp(messenger, VoiceApiImpl.shared(applicationContext).also { it.attach(this, messenger) })

        // The app's engine is a database writer: background jobs run in it
        // while it exists (ADR 0013).
        val runtime = BackgroundRuntime.get(applicationContext)
        val app = packageManager.getPackageInfo(packageName, 0)
        runtime.log.add(
            "opened version=${app.versionName}+${app.longVersionCode} app=${packageName.substringAfterLast('.')} " +
                "android=${Build.VERSION.RELEASE} maker=${Build.MANUFACTURER} model=${Build.MODEL} device=${Build.DEVICE}",
        )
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
        if (PlaceApiImpl.shared(applicationContext).onPermissionResult(requestCode)) return
        if (VoiceApiImpl.shared(applicationContext).onPermissionResult(requestCode)) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        SmsApiImpl.shared(applicationContext).attach(null)
        NoticeApiImpl.shared(applicationContext).attach(null)
        BackupApiImpl.shared(applicationContext).attach(null)
        DeviceApiImpl.shared(applicationContext).attach(null)
        ContactApiImpl.shared(applicationContext).attach(null)
        FileApiImpl.shared(applicationContext).attach(null)
        JourneyApiImpl.shared(applicationContext).attach(null)
        UsageApiImpl.shared(applicationContext).attach(null)
        PlaceApiImpl.shared(applicationContext).attach(null)
        VoiceApiImpl.shared(applicationContext).attach(null)
        connection?.close()
        connection = null
        BackgroundRuntime.get(applicationContext).gate.releaseApp(engineId(flutterEngine))
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun engineId(engine: FlutterEngine): Long = System.identityHashCode(engine).toLong()
}
