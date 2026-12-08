package com.pursoth.loopd.spikes

import android.app.ActivityManager
import android.app.KeyguardManager
import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.os.PowerManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import java.io.File
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Phase 6 spike: reads mail apps' notifications to see whether bank emails
 * can be caught on this phone (proposal Phase 6, step 1). Personal profile
 * builds only; nothing here ships in a release build.
 *
 * Every notification from an app that is not a mail app is ignored at once
 * and only counted. For a mail notification the log keeps no text: only
 * the checks in [MailNoticeText], the delay since the mail app posted it, and
 * whether Loopd's screen was open and the phone locked. A payment-like
 * mail's text is also kept with every digit replaced by #, in a separate
 * file that the lab shows on screen only and never shares.
 */
class MailNoticeSpikeService : NotificationListenerService() {
    override fun onListenerConnected() {
        connected = this
        val tray = readTray(this)
        log(this, "connected · ${state(this)} · tray: $tray")
    }

    override fun onListenerDisconnected() {
        if (connected === this) connected = null
        log(this, "disconnected")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (!MailNoticeText.isMail(sbn.packageName, sbn.notification.category)) {
            otherApps++
            return
        }
        record(this, sbn, source = "posted")
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification, rankingMap: RankingMap, reason: Int) {
        if (!MailNoticeText.isMail(sbn.packageName, sbn.notification.category)) return
        log(this, "removed ${keyId(sbn.key)} · ${MailNoticeText.removalReason(reason)}")
    }

    companion object {
        private const val TAG = "loopd.spike"
        private const val MAX_SAMPLES = 20
        const val SAMPLE_SEPARATOR = "\n\n----------\n\n"

        /** The reader while Android has it connected; null when it is not. */
        @Volatile
        var connected: MailNoticeSpikeService? = null
            private set

        /** Notifications from other apps since the process started. Counted, never read. */
        @Volatile
        var otherApps = 0
            private set

        fun component(context: Context) = ComponentName(context, MailNoticeSpikeService::class.java)

        fun logFile(context: Context) = File(context.noBackupFilesDir, "spikes/mail_log.txt")

        fun samplesFile(context: Context) = File(context.noBackupFilesDir, "spikes/mail_samples.txt")

        private fun seenFile(context: Context) = File(context.noBackupFilesDir, "spikes/mail_seen.txt")

        @Synchronized
        fun clear(context: Context) {
            listOf(logFile(context), samplesFile(context), seenFile(context)).forEach { it.delete() }
        }

        /**
         * Reads the mail notifications still in the tray, and says which of
         * them the reader had not seen arrive (missed while Loopd was frozen
         * or closed). Returns a one-line summary.
         */
        fun readTray(service: NotificationListenerService): String {
            val active = try {
                service.activeNotifications.orEmpty()
            } catch (e: Exception) {
                return "could not read (${e.javaClass.simpleName})"
            }
            val mail = active.filter { MailNoticeText.isMail(it.packageName, it.notification.category) }
            val seen = seenKeys(service)
            var missed = 0
            for (sbn in mail) {
                if (keyId(sbn.key) !in seen) {
                    missed++
                    record(service, sbn, source = "found in tray, not seen arriving")
                }
            }
            return "${mail.size} mail notifications, $missed not seen arriving"
        }

        private fun record(context: Context, sbn: StatusBarNotification, source: String) {
            val n = sbn.notification
            val extras = n.extras
            fun text(key: String) = extras.getCharSequence(key)?.toString()
            val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.joinToString("\n")
            val fields = linkedMapOf(
                "title" to text(Notification.EXTRA_TITLE),
                "text" to text(Notification.EXTRA_TEXT),
                "bigText" to text(Notification.EXTRA_BIG_TEXT),
                "subText" to text(Notification.EXTRA_SUB_TEXT),
                "summary" to text(Notification.EXTRA_SUMMARY_TEXT),
                "info" to text(Notification.EXTRA_INFO_TEXT),
                "lines" to lines,
            )
            val body = fields.filterKeys { it != "title" }.values.filterNotNull().joinToString("\n")
            val id = keyId(sbn.key)
            val again = id in seenKeys(context)
            markSeen(context, id)
            val delayS = (System.currentTimeMillis() - sbn.postTime) / 1000.0
            val summary = (n.flags and Notification.FLAG_GROUP_SUMMARY) != 0
            val head = "$source $id · ${MailNoticeText.appName(sbn.packageName)}" +
                (if (summary) " · GROUP SUMMARY" else "") +
                (if (again) " · update of one already seen" else "") +
                " · ${String.format(Locale.US, "%.1f", delayS)} s after the mail app posted it · ${state(context)}"
            if (!MailNoticeText.looksLikePayment(body)) {
                log(context, "$head · not a payment (${MailNoticeText.partLengths(fields)})")
                return
            }
            log(
                context,
                "$head · PAYMENT-LIKE · sender ${MailNoticeText.senderLabel(fields["title"])} · " +
                    "amount ${yesNo(MailNoticeText.hasAmount(body))} · account ending ${yesNo(MailNoticeText.hasEnding(body))} · " +
                    "sent to ${MailNoticeText.findAddress(linkedMapOf("subText" to fields["subText"], "summary" to fields["summary"])) ?: "not shown"} · " +
                    "parts: ${MailNoticeText.partLengths(fields)}",
            )
            saveSample(context, id, fields)
        }

        /** Whether Loopd's screen was open, and whether the phone was locked, when it arrived. */
        private fun state(context: Context): String {
            val info = ActivityManager.RunningAppProcessInfo()
            ActivityManager.getMyMemoryState(info)
            val onScreen = info.importance <= ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
            val locked = context.getSystemService(KeyguardManager::class.java).isKeyguardLocked
            val screenOn = context.getSystemService(PowerManager::class.java).isInteractive
            return "Loopd ${if (onScreen) "on screen" else "not on screen"} · phone ${if (locked) "locked" else "unlocked"}" +
                " · screen ${if (screenOn) "on" else "off"}"
        }

        private fun yesNo(value: Boolean) = if (value) "YES" else "no"

        /** A short id for a notification key; the key itself can hold the address. */
        private fun keyId(key: String): String {
            val digest = MessageDigest.getInstance("SHA-256").digest(key.toByteArray())
            return "#" + digest.take(3).joinToString("") { "%02x".format(it) }
        }

        @Synchronized
        private fun seenKeys(context: Context): Set<String> =
            seenFile(context).let { if (it.exists()) it.readLines().toSet() else emptySet() }

        @Synchronized
        private fun markSeen(context: Context, id: String) {
            val file = seenFile(context)
            val kept = (if (file.exists()) file.readLines() else emptyList()).filter { it != id }.takeLast(199) + id
            file.parentFile?.mkdirs()
            file.writeText(kept.joinToString("\n") + "\n")
        }

        @Synchronized
        private fun saveSample(context: Context, id: String, fields: Map<String, String?>) {
            val stamp = SimpleDateFormat("dd MMM HH:mm:ss", Locale.US).format(Date())
            val entry = buildString {
                append("$id · $stamp")
                for ((name, value) in fields) {
                    if (!value.isNullOrEmpty()) append("\n$name: ${MailNoticeText.maskDigits(value)}")
                }
            }
            val file = samplesFile(context)
            val old = if (file.exists()) file.readText().split(SAMPLE_SEPARATOR).filter { it.isNotBlank() } else emptyList()
            file.parentFile?.mkdirs()
            file.writeText((old.takeLast(MAX_SAMPLES - 1) + entry).joinToString(SAMPLE_SEPARATOR))
        }

        @Synchronized
        fun log(context: Context, line: String) {
            val stamp = SimpleDateFormat("dd MMM HH:mm:ss", Locale.US).format(Date())
            Log.i(TAG, "mail $line")
            try {
                val file = logFile(context)
                file.parentFile?.mkdirs()
                file.appendText("$stamp $line\n")
            } catch (e: Exception) {
                Log.w(TAG, "mail_log_write_failed type=${e.javaClass.simpleName}")
            }
        }
    }
}
