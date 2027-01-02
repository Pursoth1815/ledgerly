package com.pursoth.loopd.journeys

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import com.pursoth.loopd.LoopdActivity
import com.pursoth.loopd.background.logPosted
import com.pursoth.loopd.ring.RingItem
import com.pursoth.loopd.ring.RingKind
import com.pursoth.loopd.ring.Rings
import java.time.ZoneId

/**
 * Makes a [JourneyKeeper] on Android: the schedule in Loopd's own
 * preferences, alarm-clock alarms, and [JourneyNotices].
 *
 * The schedule is in the phone's normal (credential-encrypted) storage, so
 * after a restart the ticket comes back once the phone is first unlocked.
 */
object Journeys {
    fun keeper(context: Context): JourneyKeeper {
        val app = context.applicationContext
        val alarms = JourneyAlarms(app, JourneyReceiver.ACTION_ALARM)
        val notices = JourneyNotices(app)
        return JourneyKeeper(
            store = PrefsJourneyStore(app),
            output = object : JourneyOutput {
                override fun showing() = notices.showing()
                override fun draw(record: JourneyRecord, departAt: Long, left: Boolean, alert: Boolean) {
                    notices.draw(record, departAt, left, alert)
                    if (alert) context.logPosted("ticket")
                }
                override fun remove(tripId: String) = notices.remove(tripId)
                override fun setAlarm(tripId: String, at: Long, exact: Boolean) = alarms.set(tripId, at, exact)
                override fun cancelAlarm(tripId: String) = alarms.cancel(tripId)
            },
            now = System::currentTimeMillis,
            zone = ZoneId::systemDefault,
            exact = alarms::exactAllowed,
            boot = { Settings.Global.getInt(app.contentResolver, Settings.Global.BOOT_COUNT, 0) },
        )
    }

    /** Makes a [BookByKeeper] on Android, the same way. */
    fun bookKeeper(context: Context): BookByKeeper {
        val app = context.applicationContext
        Rings.over(app)
        val alarms = JourneyAlarms(app, JourneyReceiver.ACTION_BOOK_ALARM)
        val notices = BookByNotices(app)
        return BookByKeeper(
            store = PrefsBookByStore(app),
            output = object : BookByOutput {
                override fun showing() = notices.showing() + Rings.held(app, RingKind.TRIP)
                override fun draw(record: BookByRecord, alert: Boolean) {
                    Rings.draw(
                        app, RingKind.TRIP, record.tripId, alert,
                        ring = { RingItem.of(record, it, ZoneId.systemDefault()) },
                        quiet = { notices.draw(record, alert = false, rang = it) },
                    )
                    if (alert) context.logPosted("book_by")
                }
                override fun remove(tripId: String) {
                    Rings.end(app, RingKind.TRIP, tripId)
                    notices.remove(tripId)
                }
                override fun setAlarm(tripId: String, at: Long, exact: Boolean) = alarms.set(tripId, at, exact)
                override fun cancelAlarm(tripId: String) = alarms.cancel(tripId)
            },
            now = System::currentTimeMillis,
            zone = ZoneId::systemDefault,
            exact = alarms::exactAllowed,
            boot = { Settings.Global.getInt(app.contentResolver, Settings.Global.BOOT_COUNT, 0) },
        )
    }

    const val EXTRA_TRIP = "loopd.trip"

    /** What a journey notification opened Loopd for (see `JourneyApi.takeOpened`). */
    const val EXTRA_OPEN = "loopd.journey"

    /**
     * Opens Loopd at trip [tripId], or its Show ticket with [show]. Always the
     * Loopd that is already there (CLEAR_TOP with SINGLE_TOP): a second one
     * would be a second database writer (ADR 0013).
     */
    fun open(context: Context, tripId: String, show: Boolean): PendingIntent =
        open(context, (if (show) "show:" else "trip:") + tripId)

    /** Opens Loopd for [target], such as `book:<id>` (see `JourneyApi.takeOpened`). */
    fun open(context: Context, target: String): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        openIntent(context, target),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    fun openIntent(context: Context, target: String): Intent = Intent(context, LoopdActivity::class.java)
        .setAction("com.pursoth.loopd.journey.open.$target")
        .putExtra(EXTRA_OPEN, target)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    /** The phone's dialer with [number] filled in. Nothing is called until the owner presses call. */
    fun dialIntent(number: String): Intent = Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", number, null))

    /** Call conductor on a bus reminder. */
    fun dial(context: Context, number: String): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        dialIntent(number).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /** One of [JourneyReceiver]'s actions, for trip [tripId]. */
    fun broadcast(context: Context, action: String, tripId: String, create: Boolean = true): PendingIntent? {
        val intent = Intent(context, JourneyReceiver::class.java)
            // Its own action for each trip, or Android would share one intent.
            .setAction("$action.$tripId")
            .putExtra(EXTRA_TRIP, tripId)
        val flags = PendingIntent.FLAG_IMMUTABLE or
            if (create) PendingIntent.FLAG_UPDATE_CURRENT else PendingIntent.FLAG_NO_CREATE
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }
}

private class PrefsBookByStore(context: Context) : BookByStore {
    // Beside the journey schedule, for the same reasons.
    private val prefs = context.getSharedPreferences("journeys", Context.MODE_PRIVATE)

    override fun load(): List<BookByRecord> = runCatching {
        BookByRecord.listFromJson(prefs.getString(KEY, null))
    }.getOrDefault(emptyList())

    override fun save(records: List<BookByRecord>) {
        prefs.edit().putString(KEY, BookByRecord.listToJson(records)).commit()
    }

    companion object {
        private const val KEY = "book_by"
    }
}

private class PrefsJourneyStore(context: Context) : JourneyStore {
    // Not in the database: Kotlin must read it without Dart, such as after a
    // restart. Android's own backup is off (ADR 0011).
    private val prefs = context.getSharedPreferences("journeys", Context.MODE_PRIVATE)

    override fun load(): List<JourneyRecord> = runCatching {
        JourneyRecord.listFromJson(prefs.getString(KEY, null))
    }.getOrDefault(emptyList())

    override fun save(records: List<JourneyRecord>) {
        // Written at once: a receiver's process can end straight after.
        prefs.edit().putString(KEY, JourneyRecord.listToJson(records)).commit()
    }

    companion object {
        private const val KEY = "records"
    }
}

/**
 * Alarm-clock alarms (ADR 0008): the only kind HiOS let through on time
 * while Loopd was frozen. Without the exact-alarm permission an ordinary
 * alarm is set instead, and the keeper asks for it 10 minutes earlier.
 */
private class JourneyAlarms(private val context: Context, private val action: String) {
    private val manager = context.getSystemService(AlarmManager::class.java)

    fun exactAllowed(): Boolean = manager.canScheduleExactAlarms()

    fun set(tripId: String, at: Long, exact: Boolean) {
        val fire = Journeys.broadcast(context, action, tripId)!!
        if (exact && exactAllowed()) {
            try {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, Journeys.open(context, tripId, show = false)), fire)
                return
            } catch (_: SecurityException) {
                // Taken away a moment ago: an ordinary alarm below.
            }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, fire)
    }

    fun cancel(tripId: String) {
        Journeys.broadcast(context, action, tripId, create = false)?.let(manager::cancel)
    }
}
