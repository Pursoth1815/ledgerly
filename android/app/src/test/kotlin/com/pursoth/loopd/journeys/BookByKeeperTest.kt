package com.pursoth.loopd.journeys

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** A planned trip's Book by reminder (mockup T9), on a fake clock. */
class BookByKeeperTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    private fun at(day: Int, hour: Int, minute: Int) =
        LocalDateTime.of(2026, 12, day, hour, minute).atZone(zone).toInstant().toEpochMilli()

    private var now = at(10, 12, 0)
    private var exact = true
    private var boot = 1
    private val store = FakeStore()
    private val output = FakeOutput()
    private val keeper = BookByKeeper(store, output, { now }, { zone }, { exact }, { boot })

    // Made up: a train to book on 20 Dec 2026, when booking opens at 8:00.
    private fun trip(id: String = "t1", date: String = "2026-12-20", minute: Int = 8 * 60, version: String = "v1") = BookByRecord(
        tripId = id,
        train = true,
        date = date,
        minute = minute,
        title = "Book your train to MDU today",
        kicker = "PLANNED TRAIN · NO TICKET YET",
        headline = "Book today",
        route = "MS → MDU",
        cells = listOf(Cell("Travel", "Mon 21 Dec"), Cell("Booking", "General"), Cell("Opens", "8:00 am")),
        version = version,
    )

    private fun fireAt(time: Long) {
        now = time
        keeper.refresh()
    }

    @Test
    fun `it comes once, on the Book by day, at its time, with an alarm clock`() {
        keeper.sync(listOf(trip()))
        assertEquals(at(20, 8, 0), output.alarms["t1"])
        assertEquals(true, output.exactAlarms["t1"])
        assertTrue(output.drawn.isEmpty())

        fireAt(at(20, 8, 0))
        assertEquals(listOf("t1 alert"), output.drawn)
        assertTrue("t1" in output.showing())
        // Then only an ordinary alarm, to take it away at midnight.
        assertEquals(at(21, 0, 0), output.alarms["t1"])
        assertEquals(false, output.exactAlarms["t1"])

        fireAt(at(20, 15, 0))
        assertEquals(listOf("t1 alert"), output.drawn)
    }

    @Test
    fun `snoozed until booking opens it rings again, and stopped it stays gone`() {
        keeper.sync(listOf(trip(minute = 10 * 60 + 50)))
        fireAt(at(20, 10, 50))
        keeper.snooze("t1", at(20, 11, 0))
        assertFalse("t1" in output.showing())
        assertEquals(at(20, 11, 0), output.alarms["t1"])
        fireAt(at(20, 11, 0))
        assertEquals(listOf("t1 alert", "t1 alert"), output.drawn)
        keeper.stop("t1")
        fireAt(at(20, 11, 30))
        assertFalse("t1" in output.showing())
        assertEquals(2, output.drawn.size)
    }

    @Test
    fun `it is taken away when the Book by day ends`() {
        keeper.sync(listOf(trip()))
        fireAt(at(20, 8, 0))
        fireAt(at(21, 0, 0))
        assertFalse("t1" in output.showing())
        assertNull(output.alarms["t1"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `without exact alarms it comes 10 minutes earlier`() {
        exact = false
        keeper.sync(listOf(trip()))
        assertEquals(at(20, 7, 50), output.alarms["t1"])
        assertEquals(false, output.exactAlarms["t1"])
    }

    @Test
    fun `one whose time has passed when it is planned gets none`() {
        now = at(20, 9, 0)
        keeper.sync(listOf(trip()))
        assertTrue(output.drawn.isEmpty())
        assertNull(output.alarms["t1"])

        // Not when Loopd sends it again either.
        keeper.sync(listOf(trip()))
        assertTrue(output.drawn.isEmpty())
    }

    @Test
    fun `missed with the phone off, it still comes that day, but not the next`() {
        keeper.sync(listOf(trip(), trip(id = "t2", date = "2026-12-18")))
        boot = 2
        fireAt(at(20, 11, 0))
        assertEquals(listOf("t1 alert"), output.drawn)
        assertTrue(store.records.none { it.tripId == "t2" })
    }

    @Test
    fun `swiped away, it stays gone`() {
        keeper.sync(listOf(trip()))
        fireAt(at(20, 8, 0))
        output.swipe("t1")
        keeper.swiped("t1")
        assertNull(output.alarms["t1"])

        keeper.sync(listOf(trip()))
        fireAt(at(20, 9, 0))
        assertEquals(listOf("t1 alert"), output.drawn)
    }

    @Test
    fun `gone from the screen in the same boot counts as swiped, even unannounced`() {
        keeper.sync(listOf(trip()))
        fireAt(at(20, 8, 0))
        output.swipe("t1")
        fireAt(at(20, 9, 0))
        assertEquals(listOf("t1 alert"), output.drawn)
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `after a restart, what was showing is put back quietly`() {
        keeper.sync(listOf(trip()))
        fireAt(at(20, 8, 0))
        output.clearAll()
        boot = 2
        fireAt(at(20, 8, 5))
        assertEquals(listOf("t1 alert", "t1 quiet"), output.drawn)
    }

    @Test
    fun `a trip deleted or given its ticket is removed`() {
        keeper.sync(listOf(trip()))
        fireAt(at(20, 8, 0))
        keeper.sync(emptyList())
        assertFalse("t1" in output.showing())
        assertNull(output.alarms["t1"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `a new time is worked out again, and new words are drawn quietly`() {
        keeper.sync(listOf(trip()))
        keeper.sync(listOf(trip(minute = 11 * 60)))
        assertEquals(at(20, 11, 0), output.alarms["t1"])

        fireAt(at(20, 11, 0))
        keeper.sync(listOf(trip(minute = 11 * 60, version = "v2")))
        assertEquals(listOf("t1 alert", "t1 quiet"), output.drawn)

        // Moved to a later day while showing: taken away until then.
        keeper.sync(listOf(trip(date = "2026-12-22", minute = 11 * 60, version = "v2")))
        assertFalse("t1" in output.showing())
        assertEquals(at(22, 11, 0), output.alarms["t1"])
    }

    @Test
    fun `records survive JSON`() {
        val record = trip().copy(stage = Stage.SHOWN, shownBoot = 3)
        assertEquals(listOf(record), BookByRecord.listFromJson(BookByRecord.listToJson(listOf(record))))
        assertEquals(emptyList<BookByRecord>(), BookByRecord.listFromJson(null))
    }

    private class FakeStore : BookByStore {
        val records = mutableListOf<BookByRecord>()
        override fun load() = records.toList()
        override fun save(records: List<BookByRecord>) {
            this.records.clear()
            this.records += records
        }
    }

    private class FakeOutput : BookByOutput {
        private val shown = mutableSetOf<String>()
        val drawn = mutableListOf<String>()
        val alarms = mutableMapOf<String, Long>()
        val exactAlarms = mutableMapOf<String, Boolean>()

        fun swipe(tripId: String) = shown.remove(tripId)
        fun clearAll() = shown.clear()

        override fun showing() = shown.toSet()
        override fun draw(record: BookByRecord, alert: Boolean) {
            shown += record.tripId
            drawn += "${record.tripId} ${if (alert) "alert" else "quiet"}"
        }
        override fun remove(tripId: String) {
            shown -= tripId
        }
        override fun setAlarm(tripId: String, at: Long, exact: Boolean) {
            alarms[tripId] = at
            exactAlarms[tripId] = exact
        }
        override fun cancelAlarm(tripId: String) {
            alarms -= tripId
        }
    }
}
