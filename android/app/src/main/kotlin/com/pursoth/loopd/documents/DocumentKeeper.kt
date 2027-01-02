package com.pursoth.loopd.documents

import com.pursoth.loopd.journeys.JourneyKeeper
import com.pursoth.loopd.journeys.Stage
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import org.json.JSONArray
import org.json.JSONObject

/**
 * A Vault document's expiry reminder and where it is (Phase 8, part 3,
 * mockup V10). What it shows comes from Dart; the day it comes and the
 * stage are Kotlin's own.
 */
data class DocumentRecord(
    val documentId: String,
    /** The reminder day, a month before [expires], yyyy-mm-dd; it may be past. */
    val date: String,
    /** The expiry date, yyyy-mm-dd. */
    val expires: String,
    /** The time, in minutes after midnight. */
    val minute: Int,
    val name: String,
    /** "2 Jan". */
    val expiresText: String,
    val version: String,
    val stage: Stage = Stage.WAITING,
    /** The day it comes, worked out once, when the date is first seen. */
    val comesOn: String = "",
    /** The phone's boot count when it was last drawn. */
    val shownBoot: Int = -1,
    /** When a snoozed one rings again (ms since 1970); null when not snoozed. */
    val snoozedUntil: Long? = null,
) {
    fun dueAt(zone: ZoneId): Long =
        snoozedUntil ?: LocalDate.parse(comesOn).atStartOfDay(zone).plusMinutes(minute.toLong()).toInstant().toEpochMilli()

    /** The end of the expiry date: after it, the reminder is no longer true. */
    fun overAt(zone: ZoneId): Long = LocalDate.parse(expires).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()

    /** "Bike insurance policy expires in 31 days", as on [today]. */
    fun title(today: LocalDate): String = when (val days = ChronoUnit.DAYS.between(today, LocalDate.parse(expires))) {
        0L -> "$name expires today"
        1L -> "$name expires tomorrow"
        else -> "$name expires in $days days"
    }

    fun text(): String = "It expires on $expiresText. Renew it, then add the new copy to the Vault."

    /** What Dart sent now, with the day and stage kept. */
    fun withContentOf(other: DocumentRecord) = other.copy(stage = stage, comesOn = comesOn, shownBoot = shownBoot, snoozedUntil = snoozedUntil)

    fun toJson(): JSONObject = JSONObject()
        .put("document", documentId)
        .put("date", date)
        .put("expires", expires)
        .put("minute", minute)
        .put("name", name)
        .put("expiresText", expiresText)
        .put("version", version)
        .put("stage", stage.name)
        .put("comesOn", comesOn)
        .put("boot", shownBoot)
        .apply { snoozedUntil?.let { put("snoozed", it) } }

    companion object {
        fun fromJson(json: JSONObject) = DocumentRecord(
            documentId = json.getString("document"),
            date = json.getString("date"),
            expires = json.getString("expires"),
            minute = json.getInt("minute"),
            name = json.getString("name"),
            expiresText = json.getString("expiresText"),
            version = json.getString("version"),
            stage = Stage.valueOf(json.getString("stage")),
            comesOn = json.getString("comesOn"),
            shownBoot = json.getInt("boot"),
            snoozedUntil = if (json.has("snoozed")) json.getLong("snoozed") else null,
        )

        fun listToJson(records: List<DocumentRecord>): String =
            JSONArray().apply { records.forEach { put(it.toJson()) } }.toString()

        fun listFromJson(text: String?): List<DocumentRecord> {
            if (text.isNullOrEmpty()) return emptyList()
            val array = JSONArray(text)
            return List(array.length()) { fromJson(array.getJSONObject(it)) }
        }
    }
}

/** Where the expiry reminders are kept between runs. */
interface DocumentStore {
    fun load(): List<DocumentRecord>
    fun save(records: List<DocumentRecord>)
}

/** What the document keeper asks Android to do. */
interface DocumentOutput {
    /** The documents whose reminder is on the screen now. */
    fun showing(): Set<String>

    /** Draws [record]'s reminder. [alert] sounds; otherwise it is drawn quietly. */
    fun draw(record: DocumentRecord, title: String, text: String, alert: Boolean)
    fun remove(documentId: String)

    /** [exact] is an alarm clock; otherwise an ordinary alarm. */
    fun setAlarm(documentId: String, at: Long, exact: Boolean)
    fun cancelAlarm(documentId: String)
}

/**
 * A Vault document's expiry reminder (mockup V10), the same way as a card's
 * due-day notification ([com.pursoth.loopd.bills.BillKeeper]):
 *
 * - It comes once, at 9:00 am, a month before the expiry date, with an alarm
 *   clock (ADR 0008). Without exact alarms it comes 10 minutes earlier.
 * - A reminder day already past when the date is first seen (a date less
 *   than a month away) comes at 9:00 am the next morning instead. The day
 *   is worked out once, so it never moves on. An expiry date today or past
 *   gets none (owner, 11 Dec 2026).
 * - One missed while the phone was off still comes later, until the end of
 *   the expiry date. Swiped away or tapped, it stays gone. After a restart,
 *   what was showing is put back quietly.
 * - It is taken away when the expiry date ends, and when Dart leaves the
 *   document out: it was deleted or lost its expiry date. A new expiry date
 *   starts again.
 *
 * Unlike a bill, a reminder that is over is kept until Dart leaves it out,
 * so the same date never brings it again.
 */
class DocumentKeeper(
    private val store: DocumentStore,
    private val output: DocumentOutput,
    private val now: () -> Long,
    private val zone: () -> ZoneId,
    private val exact: () -> Boolean,
    private val boot: () -> Int,
) {
    /** Every document's expiry reminder, from Dart. One left out is removed. */
    fun sync(documents: List<DocumentRecord>) = synchronized(LOCK) {
        val before = store.load().associateBy { it.documentId }
        val showing = output.showing()
        val wanted = documents.associateBy { it.documentId }
        for (id in before.keys) {
            if (id in wanted) continue
            output.cancelAlarm(id)
            if (id in showing) output.remove(id)
        }
        val redraw = mutableSetOf<String>()
        val records = wanted.values.map { new ->
            val old = before[new.documentId]
            when {
                old == null -> fresh(new)
                // A new expiry date: it is worked out again.
                // One that came already doesn't come again when only the rule for its day changed.
                old.expires != new.expires ||
                    (old.stage == Stage.WAITING && (old.date != new.date || old.minute != new.minute)) -> {
                    if (old.documentId in showing) output.remove(old.documentId)
                    fresh(new)
                }
                else -> {
                    if (old.version != new.version) redraw += new.documentId
                    old.withContentOf(new)
                }
            }
        }
        settle(records, redraw)
    }

    /** An alarm, a restart, a new time zone, or the exact-alarm switch. */
    fun refresh() = synchronized(LOCK) { settle(store.load(), emptySet()) }

    /** Its alarm ended and nobody stopped it: its own notification is drawn now. */
    fun redraw(documentId: String) = synchronized(LOCK) { settle(store.load(), setOf(documentId)) }

    /** Swiped away, when Android tells Loopd: it stays gone. */
    fun swiped(documentId: String) = synchronized(LOCK) {
        settle(
            store.load().map { if (it.documentId == documentId && it.stage == Stage.SHOWN) it.copy(stage = Stage.GONE) else it },
            emptySet(),
        )
    }

    /** Stop on its alarm: seen, so it goes for good. */
    fun stop(documentId: String) = synchronized(LOCK) {
        output.remove(documentId)
        settle(store.load().map { if (it.documentId == documentId) it.copy(stage = Stage.GONE) else it }, emptySet())
    }

    /** Snooze on its alarm: it goes, and rings again at [until]. */
    fun snooze(documentId: String, until: Long) = synchronized(LOCK) {
        output.remove(documentId)
        settle(
            store.load().map { if (it.documentId == documentId) it.copy(stage = Stage.WAITING, snoozedUntil = until) else it },
            emptySet(),
        )
    }

    /** When [record]'s reminder comes. */
    fun dueAt(record: DocumentRecord, exact: Boolean = exact()): Long =
        record.dueAt(zone()) - if (exact) 0 else JourneyKeeper.EARLIER

    /** Seen for the first time, or with a new date: the day it comes. */
    private fun fresh(record: DocumentRecord): DocumentRecord {
        val today = java.time.Instant.ofEpochMilli(now()).atZone(zone()).toLocalDate()
        val reminderDay = LocalDate.parse(record.date)
        val comesOn = if (reminderDay.isAfter(today)) reminderDay else today.plusDays(1)
        val stage = if (comesOn.isAfter(LocalDate.parse(record.expires))) Stage.GONE else Stage.WAITING
        return record.copy(stage = stage, comesOn = comesOn.toString(), shownBoot = -1)
    }

    private fun settle(records: List<DocumentRecord>, redraw: Set<String>) {
        val at = now()
        val today = java.time.Instant.ofEpochMilli(at).atZone(zone()).toLocalDate()
        val isExact = exact()
        val bootCount = boot()
        val showing = output.showing()
        val kept = records.map { start ->
            var record = start
            var draw: Boolean? = null // true sounds, false is quiet
            if (record.stage == Stage.GONE) {
                output.cancelAlarm(record.documentId)
                return@map record
            }
            val dueAt = dueAt(record, isExact)
            val overAt = record.overAt(zone())
            if (record.stage == Stage.SHOWN && record.documentId !in showing) {
                // Gone from the screen. In the same boot it was swiped away or
                // tapped; after a restart it is put back.
                if (record.shownBoot == bootCount) record = record.copy(stage = Stage.GONE) else draw = false
            }
            if (record.stage == Stage.WAITING && at >= dueAt) {
                record = record.copy(stage = if (at < overAt) Stage.SHOWN else Stage.GONE, snoozedUntil = null)
                draw = true
            }
            if (record.stage == Stage.SHOWN && at >= overAt) {
                record = record.copy(stage = Stage.GONE)
                draw = null
                output.remove(record.documentId)
            }
            if (draw == null && record.stage == Stage.SHOWN && record.documentId in showing && record.documentId in redraw) {
                draw = false
            }
            if (draw != null && record.stage == Stage.SHOWN) {
                output.draw(record, record.title(today), record.text(), alert = draw)
                record = record.copy(shownBoot = bootCount)
            }
            when (record.stage) {
                Stage.WAITING -> output.setAlarm(record.documentId, dueAt, isExact)
                // Only to take it away when the document expires: an ordinary
                // alarm, so no alarm clock shows on the lock screen.
                Stage.SHOWN -> output.setAlarm(record.documentId, overAt, false)
                Stage.GONE -> output.cancelAlarm(record.documentId)
            }
            record
        }
        store.save(kept)
    }

    companion object {
        /** One change at a time, whichever receiver or engine makes it. */
        private val LOCK = Any()
    }
}
