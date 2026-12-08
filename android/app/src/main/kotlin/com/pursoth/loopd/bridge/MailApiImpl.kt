package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.util.Log
import com.pursoth.loopd.mail.MailReader
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Pigeon host implementation of [MailApi] (Phase 6, ADR 0018). The reader
 * itself is in the personal build only; in the store build [MailReader]
 * reads nothing and every call reports [MailAccess.UNAVAILABLE].
 */
class MailApiImpl private constructor(private val context: Context) : MailApi {
    private var activity: Activity? = null
    private var events: MailEvents? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    /** Called with the app's activity and engine, and with nulls when they go. */
    fun attach(activity: Activity?, events: MailEvents?) {
        this.activity = activity
        this.events = events
        MailReader.onChange = if (events == null) {
            null
        } else {
            {
                scope.launch {
                    runCatching { events.mailChanged() }.onFailure { Log.w(TAG, "changed_failed type=${it.javaClass.simpleName}") }
                }
            }
        }
    }

    override fun mailAccess(): MailAccess = when {
        !MailReader.available() -> MailAccess.UNAVAILABLE
        MailReader.access(context) -> MailAccess.GRANTED
        else -> MailAccess.DENIED
    }

    override fun openMailAccessSettings() {
        val component = MailReader.component(context) ?: return
        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
            .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, component.flattenToString())
        if (!start(intent)) start(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
    }

    override fun openAppInfo() {
        start(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)))
    }

    override fun openMailApp(): Boolean {
        val intent = context.packageManager.getLaunchIntentForPackage(GMAIL) ?: return false
        return start(intent)
    }

    override fun isReaderConnected(): Boolean = MailReader.isConnected()

    override fun reconnectReader() = MailReader.reconnect(context)

    override fun releaseReader() = MailReader.release()

    override fun readMailTray(addresses: List<String>): List<MailNotice> =
        MailReader.read(addresses.map { it.lowercase() }.toSet())

    private fun start(intent: Intent): Boolean {
        val host = activity
        return runCatching {
            if (host != null) host.startActivity(intent) else context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }.isSuccess
    }

    companion object {
        private const val TAG = "loopd.mail"

        /** Gmail, opened from the setup's "Open Gmail". */
        private const val GMAIL = "com.google.android.gm"

        @Volatile private var instance: MailApiImpl? = null

        fun shared(context: Context): MailApiImpl =
            instance ?: synchronized(this) {
                instance ?: MailApiImpl(context.applicationContext).also { instance = it }
            }
    }
}
