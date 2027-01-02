package com.pursoth.loopd.bills

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Settings
import com.pursoth.loopd.LoopdActivity
import com.pursoth.loopd.R
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.background.logPosted
import com.pursoth.loopd.ring.RingItem
import com.pursoth.loopd.ring.RingKind
import com.pursoth.loopd.ring.Rings
import java.time.ZoneId

/**
 * Makes a [BillKeeper] on Android, as `Journeys` does for the journey
 * notifications: the schedule in Loopd's own preferences, alarm-clock
 * alarms, and [BillNotices].
 */
object Bills {
    fun keeper(context: Context): BillKeeper {
        val app = context.applicationContext
        Rings.over(app)
        val alarms = BillAlarms(app)
        val notices = BillNotices(app)
        return BillKeeper(
            store = PrefsBillStore(app),
            output = object : BillOutput {
                override fun showing() = notices.showing() + Rings.held(app, RingKind.BILL)
                override fun draw(record: BillRecord, alert: Boolean) {
                    Rings.draw(
                        app, RingKind.BILL, record.accountId, alert,
                        ring = { RingItem.of(record, it) },
                        quiet = { notices.draw(record, alert = false, rang = it) },
                    )
                    if (alert) context.logPosted("card_bill")
                }
                override fun remove(accountId: String) {
                    Rings.end(app, RingKind.BILL, accountId)
                    notices.remove(accountId)
                }
                override fun setAlarm(accountId: String, at: Long, exact: Boolean) = alarms.set(accountId, at, exact)
                override fun cancelAlarm(accountId: String) = alarms.cancel(accountId)
            },
            now = System::currentTimeMillis,
            zone = ZoneId::systemDefault,
            exact = alarms::exactAllowed,
            boot = { Settings.Global.getInt(app.contentResolver, Settings.Global.BOOT_COUNT, 0) },
        )
    }

    const val EXTRA_ACCOUNT = "loopd.account"

    /**
     * Opens Loopd. Always the Loopd that is already there (CLEAR_TOP with
     * SINGLE_TOP): a second one would be a second database writer (ADR 0013).
     */
    fun open(context: Context): PendingIntent {
        val intent = Intent(context, LoopdActivity::class.java)
            .setAction("com.pursoth.loopd.bill.open")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

    /** One of [BillReceiver]'s actions, for card [accountId]. */
    fun broadcast(context: Context, action: String, accountId: String, create: Boolean = true): PendingIntent? {
        val intent = Intent(context, BillReceiver::class.java)
            // Its own action for each card, or Android would share one intent.
            .setAction("$action.$accountId")
            .putExtra(EXTRA_ACCOUNT, accountId)
        val flags = PendingIntent.FLAG_IMMUTABLE or
            if (create) PendingIntent.FLAG_UPDATE_CURRENT else PendingIntent.FLAG_NO_CREATE
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }
}

/** A due-day alarm, or a notification swiped away. Not exported. None of it needs Dart. */
class BillReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val accountId = intent.getStringExtra(Bills.EXTRA_ACCOUNT) ?: return
        val action = intent.action ?: return
        // Each action ends with "." and the card, so one never starts another.
        when {
            action.startsWith("$ACTION_ALARM.") -> Bills.keeper(context).refresh()
            action.startsWith("$ACTION_SWIPED.") -> Bills.keeper(context).swiped(accountId)
        }
    }

    companion object {
        const val ACTION_ALARM = "com.pursoth.loopd.bill.alarm"
        const val ACTION_SWIPED = "com.pursoth.loopd.bill.swiped"
    }
}

/**
 * Draws a card's due-day notification (mockup A8): "Kiwi bill is due today
 * · ₹11,740", and what it is. A tap opens Loopd. Nothing in it is logged.
 */
class BillNotices(context: Context) {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    fun showing(): Set<String> = manager.activeNotifications
        .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
        .map { it.tag.removePrefix(TAG) }
        .toSet()

    fun remove(accountId: String) = manager.cancel(TAG + accountId, NOTICE_ID)

    fun draw(record: BillRecord, alert: Boolean, rang: String? = null) {
        createChannel()
        val tag = TAG + record.accountId
        // Drawn again quietly, it keeps the time it first came.
        val postedAt = manager.activeNotifications.firstOrNull { it.tag == tag && it.id == NOTICE_ID }
            ?.notification?.`when`
            ?.takeUnless { alert }
            ?: System.currentTimeMillis()
        val notification = base(record.title, record.text)
            .setWhen(postedAt)
            // On the lock screen, without the amount.
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(base("Card bill due today", null).setWhen(postedAt).build())
            .setContentIntent(Bills.open(context))
            .setDeleteIntent(Bills.broadcast(context, BillReceiver.ACTION_SWIPED, record.accountId))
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
        NotificationChannel(CHANNEL, "Card bills", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "A card's bill, at 11:30 am on its due date"
        },
    )

    companion object {
        private const val TAG = "bill:"
        private const val NOTICE_ID = 5
        private const val CHANNEL = "card_bills"

        /** Credit Card violet (CLAUDE.md design rules). */
        private const val ACCENT = 0xFF6D28D9.toInt()
    }
}

private class PrefsBillStore(context: Context) : BillStore {
    // Not in the database: Kotlin must read it without Dart, such as after a
    // restart. Android's own backup is off (ADR 0011).
    private val prefs = context.getSharedPreferences("bills", Context.MODE_PRIVATE)

    override fun load(): List<BillRecord> = runCatching {
        BillRecord.listFromJson(prefs.getString(KEY, null))
    }.getOrDefault(emptyList())

    override fun save(records: List<BillRecord>) {
        // Written at once: a receiver's process can end straight after.
        prefs.edit().putString(KEY, BillRecord.listToJson(records)).commit()
    }

    companion object {
        private const val KEY = "records"
    }
}

/**
 * Alarm-clock alarms, as for the journeys (ADR 0008). Without the
 * exact-alarm permission an ordinary alarm is set instead, and the keeper
 * asks for it 10 minutes earlier.
 */
private class BillAlarms(private val context: Context) {
    private val manager = context.getSystemService(AlarmManager::class.java)

    fun exactAllowed(): Boolean = manager.canScheduleExactAlarms()

    fun set(accountId: String, at: Long, exact: Boolean) {
        val fire = Bills.broadcast(context, BillReceiver.ACTION_ALARM, accountId)!!
        if (exact && exactAllowed()) {
            try {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, Bills.open(context)), fire)
                return
            } catch (_: SecurityException) {
                // Taken away a moment ago: an ordinary alarm below.
            }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, fire)
    }

    fun cancel(accountId: String) {
        Bills.broadcast(context, BillReceiver.ACTION_ALARM, accountId, create = false)?.let(manager::cancel)
    }
}
