package com.pursoth.loopd.documents

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Settings
import com.pursoth.loopd.R
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.background.logPosted
import com.pursoth.loopd.journeys.Journeys
import com.pursoth.loopd.ring.RingItem
import com.pursoth.loopd.ring.RingKind
import com.pursoth.loopd.ring.Rings
import java.time.ZoneId

/**
 * Makes a [DocumentKeeper] on Android, as `Bills` does for the card bills:
 * the schedule in Loopd's own preferences, alarm-clock alarms, and
 * [DocumentNotices].
 */
object Documents {
    fun keeper(context: Context): DocumentKeeper {
        val app = context.applicationContext
        Rings.over(app)
        val alarms = DocumentAlarms(app)
        val notices = DocumentNotices(app)
        return DocumentKeeper(
            store = PrefsDocumentStore(app),
            output = object : DocumentOutput {
                override fun showing() = notices.showing() + Rings.held(app, RingKind.DOCUMENT)
                override fun draw(record: DocumentRecord, title: String, text: String, alert: Boolean) {
                    Rings.draw(
                        app, RingKind.DOCUMENT, record.documentId, alert,
                        ring = { RingItem.of(record, it, ZoneId.systemDefault()) },
                        quiet = { notices.draw(record.documentId, title, text, alert = false, rang = it) },
                    )
                    if (alert) context.logPosted("document")
                }
                override fun remove(documentId: String) {
                    Rings.end(app, RingKind.DOCUMENT, documentId)
                    notices.remove(documentId)
                }
                override fun setAlarm(documentId: String, at: Long, exact: Boolean) = alarms.set(documentId, at, exact)
                override fun cancelAlarm(documentId: String) = alarms.cancel(documentId)
            },
            now = System::currentTimeMillis,
            zone = ZoneId::systemDefault,
            exact = alarms::exactAllowed,
            boot = { Settings.Global.getInt(app.contentResolver, Settings.Global.BOOT_COUNT, 0) },
        )
    }

    const val EXTRA_DOCUMENT = "loopd.document"

    /** Opens Loopd at the document, after the Vault lock (see `JourneyApi.takeOpened`). */
    fun open(context: Context, documentId: String): PendingIntent = Journeys.open(context, "document:$documentId")

    /** One of [DocumentReceiver]'s actions, for [documentId]. */
    fun broadcast(context: Context, action: String, documentId: String, create: Boolean = true): PendingIntent? {
        val intent = Intent(context, DocumentReceiver::class.java)
            // Its own action for each document, or Android would share one intent.
            .setAction("$action.$documentId")
            .putExtra(EXTRA_DOCUMENT, documentId)
        val flags = PendingIntent.FLAG_IMMUTABLE or
            if (create) PendingIntent.FLAG_UPDATE_CURRENT else PendingIntent.FLAG_NO_CREATE
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }
}

/** A reminder's alarm, or its notification swiped away. Not exported. None of it needs Dart. */
class DocumentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val documentId = intent.getStringExtra(Documents.EXTRA_DOCUMENT) ?: return
        val action = intent.action ?: return
        // Each action ends with "." and the document, so one never starts another.
        when {
            action.startsWith("$ACTION_ALARM.") -> Documents.keeper(context).refresh()
            action.startsWith("$ACTION_SWIPED.") -> Documents.keeper(context).swiped(documentId)
        }
    }

    companion object {
        const val ACTION_ALARM = "com.pursoth.loopd.document.alarm"
        const val ACTION_SWIPED = "com.pursoth.loopd.document.swiped"
    }
}

/**
 * Draws a document's expiry reminder (mockup V10): "Bike insurance policy
 * expires in 31 days". On the lock screen it says only "A document expires
 * soon". A tap opens the document, after the Vault lock. Nothing in it is
 * logged.
 */
class DocumentNotices(context: Context) {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    fun showing(): Set<String> = manager.activeNotifications
        .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
        .map { it.tag.removePrefix(TAG) }
        .toSet()

    fun remove(documentId: String) = manager.cancel(TAG + documentId, NOTICE_ID)

    fun draw(documentId: String, title: String, text: String, alert: Boolean, rang: String? = null) {
        createChannel()
        val tag = TAG + documentId
        // Drawn again quietly, it keeps the time it first came.
        val postedAt = manager.activeNotifications.firstOrNull { it.tag == tag && it.id == NOTICE_ID }
            ?.notification?.`when`
            ?.takeUnless { alert }
            ?: System.currentTimeMillis()
        val notification = base(title, text)
            .setWhen(postedAt)
            // On the lock screen, without the document's name.
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(base("A document expires soon", null).setWhen(postedAt).build())
            .setContentIntent(Documents.open(context, documentId))
            .setDeleteIntent(Documents.broadcast(context, DocumentReceiver.ACTION_SWIPED, documentId))
            .setAutoCancel(true)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setOnlyAlertOnce(!alert)
            // In a group of its own with no summary, Android draws it without a
            // sound or a strip.
            .setGroup(tag)
            .setGroupAlertBehavior(if (alert) Notification.GROUP_ALERT_ALL else Notification.GROUP_ALERT_SUMMARY)
            .setSubText(rang)
            .build()
        manager.notify(tag, NOTICE_ID, notification)
    }

    private fun base(title: String, text: String?) =
        Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(ACCENT)
            .setShowWhen(true)
            .setContentTitle(title)
            .apply {
                if (text != null) {
                    setContentText(text)
                    setStyle(Notification.BigTextStyle().bigText(text))
                }
            }

    /** Its own channel, so it can be turned off apart from the others. */
    fun createChannel() = manager.createNotificationChannel(
        NotificationChannel(CHANNEL, "Vault documents", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "A document's expiry, at 9:00 am, a month before"
        },
    )

    companion object {
        private const val TAG = "document:"
        private const val NOTICE_ID = 7
        private const val CHANNEL = "vault_documents"

        /** The Vault's blue (mockup V10). */
        private const val ACCENT = 0xFF3B5BDB.toInt()
    }
}

private class PrefsDocumentStore(context: Context) : DocumentStore {
    // Not in the database: Kotlin must read it without Dart, such as after a
    // restart. Android's own backup is off (ADR 0011).
    private val prefs = context.getSharedPreferences("documents", Context.MODE_PRIVATE)

    override fun load(): List<DocumentRecord> = runCatching {
        DocumentRecord.listFromJson(prefs.getString(KEY, null))
    }.getOrDefault(emptyList())

    override fun save(records: List<DocumentRecord>) {
        // Written at once: a receiver's process can end straight after.
        prefs.edit().putString(KEY, DocumentRecord.listToJson(records)).commit()
    }

    companion object {
        private const val KEY = "records"
    }
}

/**
 * Alarm-clock alarms, as for the card bills (ADR 0008). Without the
 * exact-alarm permission an ordinary alarm is set instead, and the keeper
 * asks for it 10 minutes earlier.
 */
private class DocumentAlarms(private val context: Context) {
    private val manager = context.getSystemService(AlarmManager::class.java)

    fun exactAllowed(): Boolean = manager.canScheduleExactAlarms()

    fun set(documentId: String, at: Long, exact: Boolean) {
        val fire = Documents.broadcast(context, DocumentReceiver.ACTION_ALARM, documentId)!!
        if (exact && exactAllowed()) {
            try {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, Documents.open(context, documentId)), fire)
                return
            } catch (_: SecurityException) {
                // Taken away a moment ago: an ordinary alarm below.
            }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, fire)
    }

    fun cancel(documentId: String) {
        Documents.broadcast(context, DocumentReceiver.ACTION_ALARM, documentId, create = false)?.let(manager::cancel)
    }
}
