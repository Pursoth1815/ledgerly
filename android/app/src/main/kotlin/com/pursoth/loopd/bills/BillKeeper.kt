package com.pursoth.loopd.bills

import com.pursoth.loopd.journeys.JourneyKeeper
import com.pursoth.loopd.journeys.Stage
import java.time.LocalDate
import java.time.ZoneId
import org.json.JSONArray
import org.json.JSONObject

/**
 * A card's due-day notification and where it is (Phase 6, part 5, mockup
 * A8). What it shows comes from Dart; the stage is Kotlin's own.
 */
data class BillRecord(
    val accountId: String,
    /** The due date, yyyy-mm-dd, and the time, in minutes after midnight. */
    val date: String,
    val minute: Int,
    val title: String,
    val text: String,
    val version: String,
    val stage: Stage = Stage.WAITING,
    /** The phone's boot count when it was last drawn. */
    val shownBoot: Int = -1,
    /** When a snoozed one rings again (ms since 1970); null when not snoozed. */
    val snoozedUntil: Long? = null,
) {
    /** When it comes, in the phone's time zone now. */
    fun dueAt(zone: ZoneId): Long =
        snoozedUntil ?: LocalDate.parse(date).atStartOfDay(zone).plusMinutes(minute.toLong()).toInstant().toEpochMilli()

    /** The end of the due date: after it, "due today" is no longer true. */
    fun dayOverAt(zone: ZoneId): Long = LocalDate.parse(date).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()

    /** What Dart sent now, with the stage kept. */
    fun withContentOf(other: BillRecord) = other.copy(stage = stage, shownBoot = shownBoot, snoozedUntil = snoozedUntil)

    fun toJson(): JSONObject = JSONObject()
        .put("account", accountId)
        .put("date", date)
        .put("minute", minute)
        .put("title", title)
        .put("text", text)
        .put("version", version)
        .put("stage", stage.name)
        .put("boot", shownBoot)
        .apply { snoozedUntil?.let { put("snoozed", it) } }

    companion object {
        fun fromJson(json: JSONObject) = BillRecord(
            accountId = json.getString("account"),
            date = json.getString("date"),
            minute = json.getInt("minute"),
            title = json.getString("title"),
            text = json.getString("text"),
            version = json.getString("version"),
            stage = Stage.valueOf(json.getString("stage")),
            shownBoot = json.getInt("boot"),
            snoozedUntil = if (json.has("snoozed")) json.getLong("snoozed") else null,
        )

        fun listToJson(records: List<BillRecord>): String =
            JSONArray().apply { records.forEach { put(it.toJson()) } }.toString()

        fun listFromJson(text: String?): List<BillRecord> {
            if (text.isNullOrEmpty()) return emptyList()
            val array = JSONArray(text)
            return List(array.length()) { fromJson(array.getJSONObject(it)) }
        }
    }
}

/** Where the due-day schedule is kept between runs. */
interface BillStore {
    fun load(): List<BillRecord>
    fun save(records: List<BillRecord>)
}

/** What the bill keeper asks Android to do. */
interface BillOutput {
    /** The cards whose notification is on the screen now. */
    fun showing(): Set<String>

    /** Draws [record]. [alert] sounds; otherwise it is drawn quietly. */
    fun draw(record: BillRecord, alert: Boolean)
    fun remove(accountId: String)

    /** [exact] is an alarm clock; otherwise an ordinary alarm. */
    fun setAlarm(accountId: String, at: Long, exact: Boolean)
    fun cancelAlarm(accountId: String)
}

/**
 * A card's due-day notification (mockup A8), the same way as a Book by
 * reminder ([com.pursoth.loopd.journeys.BookByKeeper]):
 *
 * - It comes once, at 11:30 am on the due date, with an alarm clock, the
 *   only kind HiOS let through on time (ADR 0008). Without exact alarms it
 *   comes 10 minutes earlier.
 * - One whose time has passed when it is first sent is skipped. One missed
 *   while the phone was off still comes later that day, but not after it.
 * - Swiped away, it stays gone. After a restart, what was showing is put
 *   back quietly. New content, such as a new total, is drawn again quietly.
 * - It is taken away when the due date ends, and when Dart leaves the card
 *   out: the bill was paid, or the card lost its due day or was removed.
 *
 * Each card has at most one: its next bill. It keeps no state of its own.
 */
class BillKeeper(
    private val store: BillStore,
    private val output: BillOutput,
    private val now: () -> Long,
    private val zone: () -> ZoneId,
    private val exact: () -> Boolean,
    private val boot: () -> Int,
) {
    /** Every card's next due-day notification, from Dart. One left out is removed. */
    fun sync(bills: List<BillRecord>) = synchronized(LOCK) {
        val before = store.load().associateBy { it.accountId }
        val showing = output.showing()
        val wanted = bills.associateBy { it.accountId }
        for (id in before.keys) {
            if (id in wanted) continue
            output.cancelAlarm(id)
            if (id in showing) output.remove(id)
        }
        val redraw = mutableSetOf<String>()
        val records = wanted.values.map { new ->
            val old = before[new.accountId]
            when {
                old == null -> fresh(new)
                // The next bill, or a new due day: it is worked out again.
                old.date != new.date || old.minute != new.minute -> {
                    if (old.accountId in showing) output.remove(old.accountId)
                    fresh(new)
                }
                else -> {
                    if (old.version != new.version) redraw += new.accountId
                    old.withContentOf(new)
                }
            }
        }
        settle(records, redraw)
    }

    /** An alarm, a restart, a new time zone, or the exact-alarm switch. */
    fun refresh() = synchronized(LOCK) { settle(store.load(), emptySet()) }

    /** Its alarm ended and nobody stopped it: its own notification is drawn now. */
    fun redraw(accountId: String) = synchronized(LOCK) { settle(store.load(), setOf(accountId)) }

    /** Swiped away, when Android tells Loopd: it stays gone. */
    fun swiped(accountId: String) = synchronized(LOCK) {
        settle(
            store.load().map { if (it.accountId == accountId && it.stage == Stage.SHOWN) it.copy(stage = Stage.GONE) else it },
            emptySet(),
        )
    }

    /** Stop on its alarm: seen, so it goes for good. */
    fun stop(accountId: String) = synchronized(LOCK) {
        output.remove(accountId)
        settle(store.load().map { if (it.accountId == accountId) it.copy(stage = Stage.GONE) else it }, emptySet())
    }

    /** Snooze on its alarm: it goes, and rings again at [until]. */
    fun snooze(accountId: String, until: Long) = synchronized(LOCK) {
        output.remove(accountId)
        settle(
            store.load().map { if (it.accountId == accountId) it.copy(stage = Stage.WAITING, snoozedUntil = until) else it },
            emptySet(),
        )
    }

    /** When [record]'s notification comes. */
    fun dueAt(record: BillRecord, exact: Boolean = exact()): Long =
        record.dueAt(zone()) - if (exact) 0 else JourneyKeeper.EARLIER

    /** Seen for the first time, or for a new date: skipped if past. */
    private fun fresh(record: BillRecord) =
        record.copy(stage = if (dueAt(record) <= now()) Stage.GONE else Stage.WAITING, shownBoot = -1)

    private fun settle(records: List<BillRecord>, redraw: Set<String>) {
        val at = now()
        val isExact = exact()
        val bootCount = boot()
        val showing = output.showing()
        val kept = records.mapNotNull { start ->
            var record = start
            val dueAt = dueAt(record, isExact)
            val overAt = record.dayOverAt(zone())
            var draw: Boolean? = null // true sounds, false is quiet
            if (record.stage == Stage.SHOWN && record.accountId !in showing) {
                // Gone from the screen. In the same boot it was swiped away;
                // after a restart it is put back.
                if (record.shownBoot == bootCount) record = record.copy(stage = Stage.GONE) else draw = false
            }
            if (record.stage == Stage.WAITING && at >= dueAt) {
                record = record.copy(stage = if (at < overAt) Stage.SHOWN else Stage.GONE, snoozedUntil = null)
                draw = true
            }
            if (record.stage == Stage.SHOWN && at >= overAt) {
                record = record.copy(stage = Stage.GONE)
                draw = null
                output.remove(record.accountId)
            }
            if (draw == null && record.stage == Stage.SHOWN && record.accountId in showing && record.accountId in redraw) {
                draw = false
            }
            if (draw != null && record.stage == Stage.SHOWN) {
                output.draw(record, alert = draw)
                record = record.copy(shownBoot = bootCount)
            }
            when (record.stage) {
                Stage.WAITING -> output.setAlarm(record.accountId, dueAt, isExact)
                // Only to take it away at midnight: an ordinary alarm, so no
                // alarm clock shows on the lock screen.
                Stage.SHOWN -> output.setAlarm(record.accountId, overAt, false)
                Stage.GONE -> output.cancelAlarm(record.accountId)
            }
            record.takeUnless { it.stage == Stage.GONE }
        }
        store.save(kept)
    }

    companion object {
        /** One change at a time, whichever receiver or engine makes it. */
        private val LOCK = Any()
    }
}
