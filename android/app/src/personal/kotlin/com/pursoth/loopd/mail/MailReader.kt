package com.pursoth.loopd.mail

import android.app.Notification
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.service.notification.NotificationListenerService
import android.util.Log
import com.pursoth.loopd.bridge.MailNotice
import java.security.MessageDigest

/**
 * Bank emails from mail notifications, in the personal build (Phase 6,
 * ADR 0018). The store build has a [MailReader] that reads nothing.
 *
 * Called on the main thread only, as Android calls the reader.
 */
object MailReader {
    private const val TAG = "loopd.mail"

    /** The reader while Android has it connected and Loopd is on screen. */
    @Volatile
    internal var connected: BankMailReader? = null

    /** Whether a Loopd screen is showing. Set by the activity. */
    @Volatile
    var onScreen: Boolean = false

    /** Told when the tray is worth reading again. Set by the bridge. */
    var onChange: (() -> Unit)? = null

    fun available(): Boolean = true

    /** Nullable, as in the store build, which has no reader. */
    fun component(context: Context): ComponentName? = readerComponent(context)

    private fun readerComponent(context: Context) = ComponentName(context, BankMailReader::class.java)

    fun access(context: Context): Boolean =
        context.getSystemService(NotificationManager::class.java).isNotificationListenerAccessGranted(readerComponent(context))

    fun isConnected(): Boolean = connected != null

    /** Asks Android to connect the reader again; it lets go of itself if Loopd has left the screen meanwhile. */
    fun reconnect(context: Context) {
        if (!access(context)) return
        NotificationListenerService.requestRebind(readerComponent(context))
    }

    /** Lets go of the reader, so HiOS can close Loopd and SMS still arrive (ADR 0007). */
    fun release() {
        val reader = connected ?: return
        connected = null
        runCatching { reader.requestUnbind() }.onFailure { Log.w(TAG, "let_go_failed type=${it.javaClass.simpleName}") }
        Log.i(TAG, "let_go")
    }

    internal fun changed() {
        onChange?.invoke()
    }

    /** The bank email notifications in the tray sent to one of [addresses]. */
    fun read(addresses: Set<String>): List<MailNotice> {
        val reader = connected ?: return emptyList()
        if (addresses.isEmpty()) return emptyList()
        val tray = try {
            reader.activeNotifications.orEmpty()
        } catch (e: Exception) {
            // Android has just disconnected it.
            Log.w(TAG, "tray_failed type=${e.javaClass.simpleName}")
            return emptyList()
        }
        val found = ArrayList<MailNotice>()
        var mail = 0
        for (sbn in tray) {
            val n = sbn.notification
            if (!MailFilter.isMail(sbn.packageName, n.category)) continue
            mail++
            val extras = n.extras
            fun field(key: String) = extras.getCharSequence(key)?.toString()
            val address = MailFilter.receivingAddress(field(Notification.EXTRA_SUB_TEXT), field(Notification.EXTRA_SUMMARY_TEXT))
            val text = MailFilter.textOf(
                field(Notification.EXTRA_BIG_TEXT),
                field(Notification.EXTRA_TEXT),
                extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.map { it.toString() },
            )
            val summary = (n.flags and Notification.FLAG_GROUP_SUMMARY) != 0
            if (!MailFilter.wanted(sbn.packageName, n.category, summary, address, text, addresses)) continue
            found += MailNotice(
                key = keyHash(sbn.key),
                postedAt = sbn.postTime,
                address = address!!,
                sender = field(Notification.EXTRA_TITLE),
                text = text!!,
            )
        }
        // Counts only: never what a notification says.
        Log.i(TAG, "tray mail=$mail passed=${found.size}")
        return found
    }

    private fun keyHash(key: String): String =
        MessageDigest.getInstance("SHA-256").digest(key.toByteArray()).take(8).joinToString("") { "%02x".format(it) }
}
