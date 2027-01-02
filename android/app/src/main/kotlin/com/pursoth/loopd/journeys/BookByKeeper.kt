package com.pursoth.loopd.journeys

import java.time.LocalDate
import java.time.ZoneId
import org.json.JSONArray
import org.json.JSONObject

/**
 * A planned trip and where its Book by reminder is (mockup T9). What it
 * shows comes from Dart; the stage is Kotlin's own.
 */
data class BookByRecord(
    val tripId: String,
    val train: Boolean,
    /** The Book by day, yyyy-mm-dd, and the time, in minutes after midnight. */
    val date: String,
    val minute: Int,
    val title: String,
    val kicker: String,
    val headline: String,
    val route: String,
    val cells: List<Cell>,
    val version: String,
    /** When booking opens, in minutes after midnight. */
    val opens: Int = minute,
    /** "Book your Tatkal ticket", and "Chennai to Madurai, Non-AC" when it is known. */
    val ask: String = title,
    val about: String? = null,
    val stage: Stage = Stage.WAITING,
    /** The phone's boot count when it was last drawn. */
    val shownBoot: Int = -1,
    /** When a snoozed one rings again (ms since 1970); null when not snoozed. */
    val snoozedUntil: Long? = null,
) {
    /** When it comes, in the phone's time zone now. */
    fun dueAt(zone: ZoneId): Long =
        snoozedUntil ?: LocalDate.parse(date).atStartOfDay(zone).plusMinutes(minute.toLong()).toInstant().toEpochMilli()

    /** The end of the Book by day: after it, "Book today" is no longer true. */
    fun dayOverAt(zone: ZoneId): Long = LocalDate.parse(date).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()

    /** What Dart sent now, with the stage kept. */
    fun withContentOf(other: BookByRecord) = other.copy(stage = stage, shownBoot = shownBoot, snoozedUntil = snoozedUntil)

    fun toJson(): JSONObject = JSONObject()
        .put("trip", tripId)
        .put("train", train)
        .put("date", date)
        .put("minute", minute)
        .put("title", title)
        .put("kicker", kicker)
        .put("headline", headline)
        .put("route", route)
        .put("cells", JSONArray().apply { cells.forEach { put(JSONObject().put("label", it.label).put("value", it.value)) } })
        .put("version", version)
        .put("opens", opens)
        .put("ask", ask)
        .putOpt("about", about)
        .put("stage", stage.name)
        .put("boot", shownBoot)
        .apply { snoozedUntil?.let { put("snoozed", it) } }

    companion object {
        fun fromJson(json: JSONObject) = BookByRecord(
            tripId = json.getString("trip"),
            train = json.getBoolean("train"),
            date = json.getString("date"),
            minute = json.getInt("minute"),
            title = json.getString("title"),
            kicker = json.getString("kicker"),
            headline = json.getString("headline"),
            route = json.getString("route"),
            cells = json.getJSONArray("cells").let { array ->
                List(array.length()) { array.getJSONObject(it).let { cell -> Cell(cell.getString("label"), cell.getString("value")) } }
            },
            version = json.getString("version"),
            // Not in a record saved before the alarms.
            opens = json.optInt("opens", json.getInt("minute")),
            ask = json.optString("ask", json.getString("title")),
            about = if (json.has("about")) json.getString("about") else null,
            stage = Stage.valueOf(json.getString("stage")),
            shownBoot = json.getInt("boot"),
            snoozedUntil = if (json.has("snoozed")) json.getLong("snoozed") else null,
        )

        fun listToJson(records: List<BookByRecord>): String =
            JSONArray().apply { records.forEach { put(it.toJson()) } }.toString()

        fun listFromJson(text: String?): List<BookByRecord> {
            if (text.isNullOrEmpty()) return emptyList()
            val array = JSONArray(text)
            return List(array.length()) { fromJson(array.getJSONObject(it)) }
        }
    }
}

/** Where the Book by schedule is kept between runs. */
interface BookByStore {
    fun load(): List<BookByRecord>
    fun save(records: List<BookByRecord>)
}

/** What the Book by keeper asks Android to do. */
interface BookByOutput {
    /** The trips whose Book by reminder is on the screen now. */
    fun showing(): Set<String>

    /** Draws [record]'s reminder. [alert] sounds; otherwise it is drawn quietly. */
    fun draw(record: BookByRecord, alert: Boolean)
    fun remove(tripId: String)

    /** [exact] is an alarm clock; otherwise an ordinary alarm. */
    fun setAlarm(tripId: String, at: Long, exact: Boolean)
    fun cancelAlarm(tripId: String)
}

/**
 * The Book by reminder of a planned trip (proposal section 7, mockup T9):
 *
 * - It comes once, on the Book by day, at the time booking opens or the time
 *   picked with Remind me at. Without exact alarms it comes 10 minutes
 *   earlier, like the journey notifications.
 * - One whose time has passed when the trip is planned or changed is
 *   skipped. One missed while the phone was off still comes later that day,
 *   but not after it.
 * - Swiped away, it stays gone. After a restart, what was showing is put
 *   back quietly.
 * - It is taken away when the Book by day ends, when the ticket is added, and
 *   when the trip is deleted.
 *
 * Like [JourneyKeeper], it keeps no state of its own.
 */
class BookByKeeper(
    private val store: BookByStore,
    private val output: BookByOutput,
    private val now: () -> Long,
    private val zone: () -> ZoneId,
    private val exact: () -> Boolean,
    private val boot: () -> Int,
) {
    /** Every planned trip's reminder, from Dart. One left out is removed. */
    fun sync(trips: List<BookByRecord>) = synchronized(LOCK) {
        val before = store.load().associateBy { it.tripId }
        val showing = output.showing()
        val wanted = trips.associateBy { it.tripId }
        for (id in before.keys) {
            if (id in wanted) continue
            output.cancelAlarm(id)
            if (id in showing) output.remove(id)
        }
        val redraw = mutableSetOf<String>()
        val records = wanted.values.map { new ->
            val old = before[new.tripId]
            when {
                old == null -> fresh(new)
                // A new day or time: it is worked out again.
                old.date != new.date || old.minute != new.minute -> {
                    if (old.tripId in showing) output.remove(old.tripId)
                    fresh(new)
                }
                else -> {
                    if (old.version != new.version) redraw += new.tripId
                    old.withContentOf(new)
                }
            }
        }
        settle(records, redraw)
    }

    /** An alarm, a restart, a new time zone, or the exact-alarm switch. */
    fun refresh() = synchronized(LOCK) { settle(store.load(), emptySet()) }

    /** Its alarm ended and nobody stopped it: its own notification is drawn now. */
    fun redraw(tripId: String) = synchronized(LOCK) { settle(store.load(), setOf(tripId)) }

    /** Swiped away, when Android tells Loopd: it stays gone. */
    fun swiped(tripId: String) = synchronized(LOCK) {
        settle(store.load().map { if (it.tripId == tripId && it.stage == Stage.SHOWN) it.copy(stage = Stage.GONE) else it }, emptySet())
    }

    /** Stop on its alarm: seen, so it goes for good. */
    fun stop(tripId: String) = synchronized(LOCK) {
        output.remove(tripId)
        settle(store.load().map { if (it.tripId == tripId) it.copy(stage = Stage.GONE) else it }, emptySet())
    }

    /** Snooze on its alarm: it goes, and rings again at [until]. */
    fun snooze(tripId: String, until: Long) = synchronized(LOCK) {
        output.remove(tripId)
        settle(
            store.load().map { if (it.tripId == tripId) it.copy(stage = Stage.WAITING, snoozedUntil = until) else it },
            emptySet(),
        )
    }

    /** When [record]'s reminder comes. */
    fun dueAt(record: BookByRecord, exact: Boolean = exact()): Long =
        record.dueAt(zone()) - if (exact) 0 else JourneyKeeper.EARLIER

    /** Seen for the first time, or with a new day or time: skipped if past. */
    private fun fresh(record: BookByRecord) =
        record.copy(stage = if (dueAt(record) <= now()) Stage.GONE else Stage.WAITING, shownBoot = -1)

    private fun settle(records: List<BookByRecord>, redraw: Set<String>) {
        val at = now()
        val isExact = exact()
        val bootCount = boot()
        val showing = output.showing()
        val kept = records.mapNotNull { start ->
            var record = start
            val dueAt = dueAt(record, isExact)
            val overAt = record.dayOverAt(zone())
            var draw: Boolean? = null // true sounds, false is quiet
            if (record.stage == Stage.SHOWN && record.tripId !in showing) {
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
                output.remove(record.tripId)
            }
            if (draw == null && record.stage == Stage.SHOWN && record.tripId in showing && record.tripId in redraw) {
                draw = false
            }
            if (draw != null && record.stage == Stage.SHOWN) {
                output.draw(record, alert = draw)
                record = record.copy(shownBoot = bootCount)
            }
            when (record.stage) {
                Stage.WAITING -> output.setAlarm(record.tripId, dueAt, isExact)
                // Only to take it away at midnight: an ordinary alarm, so
                // no alarm clock shows on the lock screen.
                Stage.SHOWN -> output.setAlarm(record.tripId, overAt, false)
                Stage.GONE -> output.cancelAlarm(record.tripId)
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
