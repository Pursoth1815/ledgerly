package com.pursoth.loopd.journeys

import java.time.ZoneId

/** Where the schedule is kept between runs. */
interface JourneyStore {
    fun load(): List<JourneyRecord>
    fun save(records: List<JourneyRecord>)
}

/** What the keeper asks Android to do. */
interface JourneyOutput {
    /** The trips whose notification is on the screen now. */
    fun showing(): Set<String>

    /**
     * Draws [record]'s notification: the ticket once it is shown, otherwise
     * the reminder. [left] once it has left. [alert] sounds; otherwise it is
     * drawn quietly.
     */
    fun draw(record: JourneyRecord, departAt: Long, left: Boolean, alert: Boolean)
    fun remove(tripId: String)
    fun setAlarm(tripId: String, at: Long, exact: Boolean)
    fun cancelAlarm(tripId: String)
}

/**
 * The journey notification (proposal section 7, mockup T8, ADR 0008):
 *
 * - The ticket comes 15 minutes before departure, or 30 before a show, and
 *   stays until Done.
 * - The reminder with a countdown 2 hours before was removed (owner,
 *   12 Dec 2026): a reminder still waiting, or showing, from before is
 *   dropped.
 * - At departure the countdown stops: the ticket says "Left at 23:30".
 * - Without exact alarms it comes 10 minutes earlier, so it is never late.
 * - One whose time has passed when the ticket is added is skipped.
 * - One swiped away stays gone (owner, 17 Nov 2026, kept 7 Dec 2026). After a
 *   restart, what was showing is put back quietly.
 *
 * Every change runs [settle], which posts what is due and sets each trip's
 * next alarm. It keeps no state of its own, so a receiver can make one for
 * each broadcast.
 */
class JourneyKeeper(
    private val store: JourneyStore,
    private val output: JourneyOutput,
    private val now: () -> Long,
    private val zone: () -> ZoneId,
    private val exact: () -> Boolean,
    private val boot: () -> Int,
) {
    /** Every saved ticket, from Dart. One left out was deleted. */
    fun sync(journeys: List<JourneyRecord>) = synchronized(LOCK) {
        val before = store.load().associateBy { it.tripId }
        val showing = output.showing()
        val wanted = journeys.associateBy { it.tripId }
        for ((id, old) in before) {
            if (id in wanted) continue
            output.cancelAlarm(id)
            if (id in showing) output.remove(id)
        }
        val redraw = mutableSetOf<String>()
        val records = wanted.values.map { new ->
            val old = before[new.tripId]
            when {
                old == null -> fresh(new)
                // A new departure time: both are worked out again.
                !old.sameDeparture(new) -> {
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

    /** Done on the ticket: it goes and does not come back. */
    fun done(tripId: String) = synchronized(LOCK) {
        output.remove(tripId)
        settle(store.load().map { if (it.tripId == tripId) it.over() else it }, emptySet())
    }

    /** Swiped away, when Android tells Loopd: it stays gone. */
    fun swiped(tripId: String) = synchronized(LOCK) {
        settle(store.load().map { if (it.tripId == tripId) it.dismissed() else it }, emptySet())
    }

    /** When the reminder and the ticket come for [record], leaving at [departAt]. */
    private fun times(record: JourneyRecord, departAt: Long, exact: Boolean = exact()): Pair<Long, Long> {
        val early = if (exact) 0 else EARLIER
        return (departAt - REMINDER_BEFORE - early) to (departAt - record.ticketBefore - early)
    }

    /** A ticket seen for the first time: anything already past is skipped. */
    private fun fresh(record: JourneyRecord): JourneyRecord {
        val (_, ticketAt) = times(record, record.departAt(zone()))
        val at = now()
        return record.copy(
            reminder = Stage.GONE,
            ticket = if (ticketAt <= at) Stage.GONE else Stage.WAITING,
            shownBoot = -1,
            drawnLeft = false,
        )
    }

    private fun settle(records: List<JourneyRecord>, redraw: Set<String>) {
        val at = now()
        val isExact = exact()
        val bootCount = boot()
        val showing = output.showing()
        val kept = records.mapNotNull { start ->
            var record = start
            if (record.reminder != Stage.GONE) {
                // Kept from before the reminder was removed.
                if (record.reminder == Stage.SHOWN && record.ticket != Stage.SHOWN) output.remove(record.tripId)
                record = record.copy(reminder = Stage.GONE)
            }
            val departAt = record.departAt(zone())
            val (remindAt, ticketAt) = times(record, departAt, isExact)
            var draw: Boolean? = null // true sounds, false is quiet
            if (record.showing && record.tripId !in showing) {
                // Gone from the screen. In the same boot it was swiped away;
                // after a restart it is put back.
                if (record.shownBoot == bootCount) record = record.dismissed() else draw = false
            }
            if (record.ticket == Stage.WAITING && at >= ticketAt) {
                record = record.copy(ticket = Stage.SHOWN, reminder = Stage.GONE)
                draw = true
            } else if (record.reminder == Stage.WAITING && at >= remindAt) {
                record = record.copy(reminder = Stage.SHOWN)
                draw = true
            } else if (record.reminder == Stage.SHOWN && at >= ticketAt) {
                // A reminder put back after a restart, when the ticket was
                // already skipped or over: nothing to count down to.
                record = record.copy(reminder = Stage.GONE)
                draw = null
                output.remove(record.tripId)
            }
            val left = at >= departAt
            if (draw == null && record.showing && record.tripId in showing) {
                if (record.tripId in redraw || (left && !record.drawnLeft)) draw = false
            }
            if (draw != null && record.showing) {
                output.draw(record, departAt, left, alert = draw)
                record = record.copy(shownBoot = bootCount, drawnLeft = left)
            }
            when (val next = nextAlarm(record, departAt, remindAt, ticketAt, at)) {
                null -> output.cancelAlarm(record.tripId)
                else -> output.setAlarm(record.tripId, next, isExact)
            }
            record.takeUnless { it.finished }
        }
        store.save(kept)
    }

    /** The next time anything changes for [record], or null. */
    private fun nextAlarm(record: JourneyRecord, departAt: Long, remindAt: Long, ticketAt: Long, at: Long): Long? =
        listOfNotNull(
            remindAt.takeIf { record.reminder == Stage.WAITING },
            ticketAt.takeIf { record.ticket == Stage.WAITING },
            // To say "Left at" on what is showing.
            departAt.takeIf { !record.finished && !(record.showing && record.drawnLeft) },
        ).filter { it > at }.minOrNull()

    private fun JourneyRecord.dismissed() = copy(
        reminder = if (reminder == Stage.SHOWN) Stage.GONE else reminder,
        ticket = if (ticket == Stage.SHOWN) Stage.GONE else ticket,
    )

    private fun JourneyRecord.over() = copy(reminder = Stage.GONE, ticket = Stage.GONE)

    companion object {
        const val REMINDER_BEFORE = 2 * 60 * 60_000L

        /** How much earlier both come without exact alarms (owner, 17 Nov 2026). */
        const val EARLIER = 10 * 60_000L

        /** One change at a time, whichever receiver or engine makes it. */
        private val LOCK = Any()
    }
}
