package com.pursoth.loopd.tasks

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.provider.Settings
import com.pursoth.loopd.R
import com.pursoth.loopd.background.BackgroundJobWorker
import com.pursoth.loopd.background.BackgroundRunLog
import com.pursoth.loopd.background.BackgroundRuntime
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.background.logPosted
import com.pursoth.loopd.journeys.Journeys
import com.pursoth.loopd.ring.RingItem
import com.pursoth.loopd.ring.RingKind
import com.pursoth.loopd.ring.Rings
import java.time.ZoneId

/**
 * Makes a [TaskKeeper] on Android, as `Bills` does for the card bills: the
 * schedule in Loopd's own preferences, alarm-clock alarms, and [TaskNotices].
 */
object Tasks {
    fun keeper(context: Context): TaskKeeper {
        val app = context.applicationContext
        Rings.over(app)
        val alarms = TaskAlarms(app)
        val notices = TaskNotices(app)
        return TaskKeeper(
            store = PrefsTaskStore(app),
            output = object : TaskOutput {
                override fun showing() = notices.showing() + Rings.held(app, RingKind.TASK)
                override fun draw(record: TaskRecord, alert: Boolean, snoozeMinutes: Int) {
                    // A reminder rings like an alarm; the daily summary only sounds once.
                    if (record.isSummary) {
                        notices.draw(record, alert, snoozeMinutes)
                    } else {
                        Rings.draw(
                            app, RingKind.TASK, record.key, alert,
                            ring = { RingItem.of(record, PrefsTaskStore(app).rules(), it) },
                            quiet = { notices.draw(record, alert = false, snoozeMinutes, rang = it) },
                        )
                    }
                    if (alert) context.logPosted("task")
                }
                override fun remove(key: String) {
                    Rings.end(app, RingKind.TASK, key)
                    notices.remove(key)
                }
                override fun setAlarm(key: String, at: Long, exact: Boolean) = alarms.set(key, at, exact)
                override fun cancelAlarm(key: String) = alarms.cancel(key)
            },
            now = System::currentTimeMillis,
            zone = ZoneId::systemDefault,
            exact = alarms::exactAllowed,
            boot = { Settings.Global.getInt(app.contentResolver, Settings.Global.BOOT_COUNT, 0) },
        )
    }

    const val EXTRA_KEY = "loopd.task"

    /** Opens Loopd on Planner, Tasks (see `JourneyApi.takeOpened`). */
    fun open(context: Context, record: TaskRecord): PendingIntent =
        Journeys.open(context, if (record.isSummary) "tasks:summary" else "task:${record.taskId}")

    /** One of [TaskReceiver]'s actions, for [key]. */
    fun broadcast(context: Context, action: String, key: String, create: Boolean = true): PendingIntent? {
        val intent = Intent(context, TaskReceiver::class.java)
            // Its own action for each reminder, or Android would share one intent.
            .setAction("$action.$key")
            .putExtra(EXTRA_KEY, key)
        val flags = PendingIntent.FLAG_IMMUTABLE or
            if (create) PendingIntent.FLAG_UPDATE_CURRENT else PendingIntent.FLAG_NO_CREATE
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }
}

/**
 * A task alarm, Done, Snooze, or a notification swiped away. Not exported:
 * only Loopd's own alarms and buttons reach it. Only Done needs Dart, to tick
 * the task: it is queued as a job, so the tap is never lost.
 */
class TaskReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val key = intent.getStringExtra(Tasks.EXTRA_KEY) ?: return
        val action = intent.action ?: return
        // Each action ends with "." and the key, so one never starts another.
        when {
            action.startsWith("$ACTION_ALARM.") -> Tasks.keeper(context).refresh()
            action.startsWith("$ACTION_SNOOZE.") -> Tasks.keeper(context).snooze(key)
            action.startsWith("$ACTION_SWIPED.") -> Tasks.keeper(context).swiped(key)
            action.startsWith("$ACTION_DONE.") -> {
                val record = Tasks.keeper(context).done(key) ?: return
                if (record.isSummary) return
                BackgroundRuntime.get(context).log.add("task_action action=done start_job=$JOB", BackgroundRunLog.REMIND)
                BackgroundJobWorker.enqueue(
                    context,
                    JOB,
                    uniqueName = "task_${record.taskId}",
                    expedited = true,
                    // Ids and codes only (ADR 0013).
                    payload = "done:${record.taskId}:${record.version}",
                    afterExisting = true,
                )
            }
        }
    }

    companion object {
        const val ACTION_ALARM = "com.pursoth.loopd.task.alarm"
        const val ACTION_DONE = "com.pursoth.loopd.task.done"
        const val ACTION_SNOOZE = "com.pursoth.loopd.task.snooze"
        const val ACTION_SWIPED = "com.pursoth.loopd.task.swiped"

        /** The Dart job (`TaskActionJob`). */
        const val JOB = "task.act"
    }
}

/**
 * Draws a task reminder, with Done and Snooze (10g's preview), a payment's,
 * with Paid and Snooze, or the daily summary. A tap opens Loopd on Tasks. Nothing in it is logged.
 */
class TaskNotices(context: Context) {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    fun showing(): Set<String> = manager.activeNotifications
        .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
        .map { it.tag.removePrefix(TAG) }
        .toSet()

    fun remove(key: String) = manager.cancel(TAG + key, NOTICE_ID)

    fun draw(record: TaskRecord, alert: Boolean, snoozeMinutes: Int, rang: String? = null) {
        createChannels()
        val tag = TAG + record.key
        // Drawn again quietly, it keeps the time it first came.
        val postedAt = manager.activeNotifications.firstOrNull { it.tag == tag && it.id == NOTICE_ID }
            ?.notification?.`when`
            ?.takeUnless { alert }
            ?: System.currentTimeMillis()
        val channel = if (record.isSummary) SUMMARY_CHANNEL else CHANNEL
        val hidden = if (record.isSummary) "Daily task summary" else "Task reminder"
        val notification = base(channel, record.title, record.text)
            .setWhen(postedAt)
            // On the lock screen, without the task.
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(base(channel, hidden, null).setWhen(postedAt).build())
            .setContentIntent(Tasks.open(context, record))
            .setDeleteIntent(Tasks.broadcast(context, TaskReceiver.ACTION_SWIPED, record.key))
            .setAutoCancel(true)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setOnlyAlertOnce(!alert)
            // In a group of its own with no summary, Android draws it without a
            // sound or a strip.
            .setGroup(tag)
            .setGroupAlertBehavior(if (alert) Notification.GROUP_ALERT_ALL else Notification.GROUP_ALERT_SUMMARY)
            .setSubText(rang)
            .apply {
                if (!record.isSummary) {
                    // Done changes Loopd's data, so it needs the phone unlocked,
                    // as the payment buttons do (ADR 0008). Snooze does not.
                    // Paid only opens the expense form: the reminder stays
                    // until that is saved (Phase 12, part 1).
                    val act = if (record.payment) {
                        Notification.Action.Builder(null as Icon?, "Paid", Journeys.open(context, "pay:${record.taskId}"))
                    } else {
                        Notification.Action.Builder(null as Icon?, "Done", Tasks.broadcast(context, TaskReceiver.ACTION_DONE, record.key))
                    }
                    addAction(act.setAuthenticationRequired(true).build())
                    addAction(
                        Notification.Action.Builder(
                            null as Icon?,
                            "Snooze ${snoozeText(snoozeMinutes)}",
                            Tasks.broadcast(context, TaskReceiver.ACTION_SNOOZE, record.key),
                        ).build(),
                    )
                }
            }
            .build()
        manager.notify(tag, NOTICE_ID, notification)
    }

    private fun base(channel: String, title: String, text: String?) =
        Notification.Builder(context, channel)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(ACCENT)
            .setShowWhen(true)
            .setContentTitle(title)
            .apply {
                if (text != null) {
                    setContentText(text.lineSequence().first())
                    setStyle(Notification.BigTextStyle().bigText(text))
                }
            }

    /** Their own channels, so each can be turned off apart from the others. */
    fun createChannels() {
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "Task reminders", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "A task, at its time or the lead you chose"
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(SUMMARY_CHANNEL, "Daily task summary", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Overdue and today's tasks, once a day at the time you chose"
            },
        )
    }

    companion object {
        private const val TAG = "tasks."
        private const val NOTICE_ID = 6
        private const val CHANNEL = "task_reminders"
        private const val SUMMARY_CHANNEL = "task_summary"

        /** The notes and tasks sand, light theme (10g). */
        private const val ACCENT = 0xFF735E3B.toInt()

        /** "10 min", "30 min" or "1 hour", as 10g says it. */
        fun snoozeText(minutes: Int): String = if (minutes % 60 == 0) {
            val hours = minutes / 60
            if (hours == 1) "1 hour" else "$hours hours"
        } else {
            "$minutes min"
        }
    }
}

private class PrefsTaskStore(context: Context) : TaskStore {
    // Not in the database: Kotlin must read it without Dart, such as after a
    // restart. Android's own backup is off (ADR 0011).
    private val prefs = context.getSharedPreferences("tasks", Context.MODE_PRIVATE)

    override fun load(): List<TaskRecord> = runCatching {
        TaskRecord.listFromJson(prefs.getString(KEY, null))
    }.getOrDefault(emptyList())

    override fun save(records: List<TaskRecord>) {
        // Written at once: a receiver's process can end straight after.
        prefs.edit().putString(KEY, TaskRecord.listToJson(records)).commit()
    }

    override fun rules() = TaskRules(
        snoozeMinutes = prefs.getInt(KEY_SNOOZE, 30),
        quietHours = prefs.getBoolean(KEY_QUIET, false),
    )

    override fun saveRules(rules: TaskRules) {
        prefs.edit().putInt(KEY_SNOOZE, rules.snoozeMinutes).putBoolean(KEY_QUIET, rules.quietHours).commit()
    }

    companion object {
        private const val KEY = "records"
        private const val KEY_SNOOZE = "snooze_minutes"
        private const val KEY_QUIET = "quiet_hours"
    }
}

/**
 * Alarm-clock alarms, as for the journeys (ADR 0008). Without the
 * exact-alarm permission an ordinary alarm is set instead, and the keeper
 * asks for it 10 minutes earlier.
 */
private class TaskAlarms(private val context: Context) {
    private val manager = context.getSystemService(AlarmManager::class.java)

    fun exactAllowed(): Boolean = manager.canScheduleExactAlarms()

    fun set(key: String, at: Long, exact: Boolean) {
        val fire = Tasks.broadcast(context, TaskReceiver.ACTION_ALARM, key)!!
        if (exact && exactAllowed()) {
            try {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, Journeys.open(context, "tasks:summary")), fire)
                return
            } catch (_: SecurityException) {
                // Taken away a moment ago: an ordinary alarm below.
            }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, fire)
    }

    fun cancel(key: String) {
        Tasks.broadcast(context, TaskReceiver.ACTION_ALARM, key, create = false)?.let(manager::cancel)
    }
}
