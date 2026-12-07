package com.pursoth.loopd.journeys

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.provider.Settings
import com.pursoth.loopd.MainActivity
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
        val alarms = JourneyAlarms(app)
        val notices = JourneyNotices(app)
        return JourneyKeeper(
            store = PrefsJourneyStore(app),
            output = object : JourneyOutput {
                override fun showing() = notices.showing()
                override fun draw(record: JourneyRecord, departAt: Long, left: Boolean, alert: Boolean) =
                    notices.draw(record, departAt, left, alert)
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

    const val EXTRA_TRIP = "loopd.trip"

    /** What a journey notification opened Loopd for (see `JourneyApi.takeOpened`). */
    const val EXTRA_OPEN = "loopd.journey"

    /**
     * Opens Loopd at trip [tripId], or its Show ticket with [show]. Always the
     * Loopd that is already there (CLEAR_TOP with SINGLE_TOP): a second one
     * would be a second database writer (ADR 0013).
     */
    fun open(context: Context, tripId: String, show: Boolean): PendingIntent {
        val target = (if (show) "show:" else "trip:") + tripId
        val intent = Intent(context, MainActivity::class.java)
            .setAction("com.pursoth.loopd.journey.open.$target")
            .putExtra(EXTRA_OPEN, target)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }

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
private class JourneyAlarms(private val context: Context) {
    private val manager = context.getSystemService(AlarmManager::class.java)

    fun exactAllowed(): Boolean = manager.canScheduleExactAlarms()

    fun set(tripId: String, at: Long, exact: Boolean) {
        val fire = Journeys.broadcast(context, JourneyReceiver.ACTION_ALARM, tripId)!!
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
        Journeys.broadcast(context, JourneyReceiver.ACTION_ALARM, tripId, create = false)?.let(manager::cancel)
    }
}
