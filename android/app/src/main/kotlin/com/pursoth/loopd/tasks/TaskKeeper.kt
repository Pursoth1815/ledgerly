package com.pursoth.loopd.tasks

import com.pursoth.loopd.journeys.JourneyKeeper
import com.pursoth.loopd.journeys.Stage
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import org.json.JSONArray
import org.json.JSONObject

/**
 * A task's reminder, or the daily summary for one day (Phase 7, part 3,
 * mockup 10g), and where it is. What it shows and when it comes are Dart's;
 * the stage and a snooze are Kotlin's own.
 */
data class TaskRecord(
    /** `task:<id>` or `summary:<yyyy-mm-dd>`. */
    val key: String,
    /** When it comes, yyyy-mm-dd, and minutes after midnight. */
    val date: String,
    val minute: Int,
    val title: String,
    val text: String,
    val version: String,
    val stage: Stage = Stage.WAITING,
    /** The phone's boot count when it was last drawn. */
    val shownBoot: Int = -1,
    /** When a snoozed reminder comes again (ms since 1970); null when not snoozed. */
    val snoozedUntil: Long? = null,
    /** A payment: Paid opens Loopd at the expense form, in place of Done. */
    val payment: Boolean = false,
) {
    val isSummary: Boolean get() = key.startsWith(SUMMARY)

    /** The task's id; empty for a summary. */
    val taskId: String get() = if (isSummary) "" else key.removePrefix(TASK)

    /** When it comes, in the phone's time zone now. */
    fun dueAt(zone: ZoneId): Long =
        snoozedUntil ?: LocalDate.parse(date).atStartOfDay(zone).plusMinutes(minute.toLong()).toInstant().toEpochMilli()

    /** The end of a summary's day: after it, "today" is no longer true. */
    fun dayOverAt(zone: ZoneId): Long = LocalDate.parse(date).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()

    /** What Dart sent now, with the stage and a snooze kept. */
    fun withContentOf(other: TaskRecord) = other.copy(stage = stage, shownBoot = shownBoot, snoozedUntil = snoozedUntil)

    fun toJson(): JSONObject = JSONObject()
        .put("key", key)
        .put("date", date)
        .put("minute", minute)
        .put("title", title)
        .put("text", text)
        .put("version", version)
        .put("stage", stage.name)
        .put("boot", shownBoot)
        .put("payment", payment)
        .apply { snoozedUntil?.let { put("snoozed", it) } }

    companion object {
        const val TASK = "task:"
        const val SUMMARY = "summary:"

        fun fromJson(json: JSONObject) = TaskRecord(
            key = json.getString("key"),
            date = json.getString("date"),
            minute = json.getInt("minute"),
            title = json.getString("title"),
            text = json.getString("text"),
            version = json.getString("version"),
            stage = Stage.valueOf(json.getString("stage")),
            shownBoot = json.getInt("boot"),
            snoozedUntil = if (json.has("snoozed")) json.getLong("snoozed") else null,
            // Not in a record saved before version 31.
            payment = json.optBoolean("payment", false),
        )

        fun listToJson(records: List<TaskRecord>): String =
            JSONArray().apply { records.forEach { put(it.toJson()) } }.toString()

        fun listFromJson(text: String?): List<TaskRecord> {
            if (text.isNullOrEmpty()) return emptyList()
            val array = JSONArray(text)
            return List(array.length()) { fromJson(array.getJSONObject(it)) }
        }
    }
}

/** How long Snooze waits, and whether quiet hours hold it (10g). */
data class TaskRules(val snoozeMinutes: Int = 30, val quietHours: Boolean = false)

/** Where the task schedule is kept between runs. */
interface TaskStore {
    fun load(): List<TaskRecord>
    fun save(records: List<TaskRecord>)
    fun rules(): TaskRules
    fun saveRules(rules: TaskRules)
}

/** What the task keeper asks Android to do. */
interface TaskOutput {
    /** The keys whose notification is on the screen now. */
    fun showing(): Set<String>

    /** Draws [record]. [alert] sounds; otherwise it is drawn quietly. */
    fun draw(record: TaskRecord, alert: Boolean, snoozeMinutes: Int)
    fun remove(key: String)

    /** [exact] is an alarm clock; otherwise an ordinary alarm. */
    fun setAlarm(key: String, at: Long, exact: Boolean)
    fun cancelAlarm(key: String)
}

/**
 * Task reminders and the daily summary (proposal section 8, mockup 10g), the
 * way the card bills' notification works ([com.pursoth.loopd.bills.BillKeeper]):
 *
 * - Each comes once, at the time Dart worked out, with an alarm clock, the
 *   only kind HiOS let through on time (ADR 0008). Without exact alarms it
 *   comes 10 minutes earlier.
 * - One whose time has passed when it is first sent is skipped. One missed
 *   while the phone was off still comes: the task is still to do. A missed
 *   summary comes only on its own day.
 * - A reminder stays until Done, Snooze or a swipe, or until Dart leaves the
 *   task out (done, deleted, or no reminder). A summary goes at the end of
 *   its day.
 * - Snooze takes it away and brings it back after the snooze; with quiet
 *   hours, one that would come between 22:00 and 07:00 comes at 07:00
 *   (owner, 11 Dec 2026).
 * - Swiped away, it stays gone. After a restart, what was showing is put
 *   back quietly. New content is drawn again quietly.
 */
class TaskKeeper(
    private val store: TaskStore,
    private val output: TaskOutput,
    private val now: () -> Long,
    private val zone: () -> ZoneId,
    private val exact: () -> Boolean,
    private val boot: () -> Int,
) {
    /** Every reminder and summary from Dart, with the snooze rules. One left out is removed. */
    fun sync(records: List<TaskRecord>, rules: TaskRules) = synchronized(LOCK) {
        store.saveRules(rules)
        val before = store.load().associateBy { it.key }
        val showing = output.showing()
        val wanted = records.associateBy { it.key }
        for (key in before.keys) {
            if (key in wanted) continue
            output.cancelAlarm(key)
            if (key in showing) output.remove(key)
        }
        val redraw = mutableSetOf<String>()
        val kept = wanted.values.map { new ->
            val old = before[new.key]
            when {
                old == null -> fresh(new)
                // A new time, or a repeating task's next date: worked out again.
                old.date != new.date || old.minute != new.minute -> {
                    if (old.key in showing) output.remove(old.key)
                    fresh(new)
                }
                else -> {
                    if (old.version != new.version) redraw += new.key
                    old.withContentOf(new)
                }
            }
        }
        settle(kept, redraw)
    }

    /** An alarm, a restart, a new time zone, or the exact-alarm switch. */
    fun refresh() = synchronized(LOCK) { settle(store.load(), emptySet()) }

    /** Its alarm ended and nobody stopped it: its own notification is drawn now. */
    fun redraw(key: String) = synchronized(LOCK) { settle(store.load(), setOf(key)) }

    /** Swiped away, when Android tells Loopd: it stays gone. */
    fun swiped(key: String) = synchronized(LOCK) {
        settle(store.load().map { if (it.key == key && it.stage == Stage.SHOWN) it.copy(stage = Stage.GONE) else it }, emptySet())
    }

    /**
     * Done on a reminder: it goes at once, and the caller ticks the task in
     * Dart. Returns the record as it was, for its version; null when it was
     * no longer there.
     */
    fun done(key: String): TaskRecord? = synchronized(LOCK) {
        val records = store.load()
        val record = records.firstOrNull { it.key == key } ?: return@synchronized null
        output.remove(key)
        settle(records.map { if (it.key == key) it.copy(stage = Stage.GONE) else it }, emptySet())
        record
    }

    /** Snooze on a reminder: it goes, and comes back after the snooze. */
    fun snooze(key: String) = synchronized(LOCK) {
        val rules = store.rules()
        val until = holdForQuiet(now() + rules.snoozeMinutes * 60_000L, rules)
        output.remove(key)
        settle(
            store.load().map {
                if (it.key == key && !it.isSummary) it.copy(stage = Stage.WAITING, snoozedUntil = until) else it
            },
            emptySet(),
        )
    }

    /** When [record]'s notification comes. */
    fun dueAt(record: TaskRecord, exact: Boolean = exact()): Long =
        record.dueAt(zone()) - if (exact) 0 else JourneyKeeper.EARLIER

    /** [at], or 07:00 when it falls in quiet hours (22:00 to 07:00) and they are on. */
    fun holdForQuiet(at: Long, rules: TaskRules): Long {
        if (!rules.quietHours) return at
        val local = Instant.ofEpochMilli(at).atZone(zone())
        val minute = local.hour * 60 + local.minute
        val day = when {
            minute >= QUIET_FROM -> local.toLocalDate().plusDays(1)
            minute < QUIET_UNTIL -> local.toLocalDate()
            else -> return at
        }
        return day.atStartOfDay(zone()).plusMinutes(QUIET_UNTIL.toLong()).toInstant().toEpochMilli()
    }

    /** Seen for the first time, or for a new time: skipped if past. */
    private fun fresh(record: TaskRecord) = record.copy(
        stage = if (dueAt(record) <= now()) Stage.GONE else Stage.WAITING,
        shownBoot = -1,
        snoozedUntil = null,
    )

    private fun settle(records: List<TaskRecord>, redraw: Set<String>) {
        val at = now()
        val isExact = exact()
        val bootCount = boot()
        val snoozeMinutes = store.rules().snoozeMinutes
        val showing = output.showing()
        val kept = records.mapNotNull { start ->
            var record = start
            val dueAt = dueAt(record, isExact)
            val overAt = if (record.isSummary) record.dayOverAt(zone()) else Long.MAX_VALUE
            var draw: Boolean? = null // true sounds, false is quiet
            if (record.stage == Stage.SHOWN && record.key !in showing) {
                // Gone from the screen. In the same boot it was swiped away
                // or tapped; after a restart it is put back.
                if (record.shownBoot == bootCount) record = record.copy(stage = Stage.GONE) else draw = false
            }
            if (record.stage == Stage.WAITING && at >= dueAt) {
                record = record.copy(stage = if (at < overAt) Stage.SHOWN else Stage.GONE, snoozedUntil = null)
                draw = true
            }
            if (record.stage == Stage.SHOWN && at >= overAt) {
                record = record.copy(stage = Stage.GONE)
                draw = null
                output.remove(record.key)
            }
            if (draw == null && record.stage == Stage.SHOWN && record.key in showing && record.key in redraw) {
                draw = false
            }
            if (draw != null && record.stage == Stage.SHOWN) {
                output.draw(record, alert = draw, snoozeMinutes = snoozeMinutes)
                record = record.copy(shownBoot = bootCount)
            }
            when {
                record.stage == Stage.WAITING -> output.setAlarm(record.key, dueAt, isExact)
                // A summary only, to take it away at midnight: an ordinary
                // alarm, so no alarm clock shows on the lock screen.
                record.stage == Stage.SHOWN && record.isSummary -> output.setAlarm(record.key, overAt, false)
                else -> output.cancelAlarm(record.key)
            }
            record.takeUnless { it.stage == Stage.GONE }
        }
        store.save(kept)
    }

    companion object {
        /** One change at a time, whichever receiver or engine makes it. */
        private val LOCK = Any()

        /** Quiet hours, in minutes after midnight (proposal section 9). */
        const val QUIET_FROM = 22 * 60
        const val QUIET_UNTIL = 7 * 60
    }
}
