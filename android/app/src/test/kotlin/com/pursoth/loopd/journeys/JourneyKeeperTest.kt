package com.pursoth.loopd.journeys

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The journey notification (proposal section 7, mockup T8), on a fake clock. */
class JourneyKeeperTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    // Made up: a train on 10 Dec 2026 at 23:30.
    private val departAt = at(10, 23, 30)

    private fun at(day: Int, hour: Int, minute: Int) =
        LocalDateTime.of(2026, 12, day, hour, minute).atZone(zone).toInstant().toEpochMilli()

    private var now = at(10, 12, 0)
    private var exact = true
    private var boot = 1
    private val store = FakeStore()
    private val output = FakeOutput()
    private val keeper = JourneyKeeper(store, output, { now }, { zone }, { exact }, { boot })

    private fun journey(id: String = "t1", minute: Int = 23 * 60 + 30, version: String = "v1") = JourneyRecord(
        tripId = id,
        train = true,
        date = "2026-12-10",
        departMinute = minute,
        departText = "23:30",
        kicker = "TRAIN 12653",
        route = "MS → TPJ · 23:30",
        detail = "Thu 10 Dec · SL",
        cells = listOf(Cell("Coach", "S7"), Cell("Berth", "80")),
        reference = Cell("PNR", "4100000001"),
        version = version,
    )

    /** Moves the clock to [time] and fires the alarm, as Android would. */
    private fun fireAt(time: Long) {
        now = time
        keeper.refresh()
    }

    @Test
    fun `only the ticket comes, 15 minutes before, with no reminder 2 hours before`() {
        keeper.sync(listOf(journey()))
        assertEquals(at(10, 23, 15), output.alarms["t1"])
        assertTrue(output.drawn.isEmpty())

        fireAt(at(10, 21, 30))
        assertTrue(output.drawn.isEmpty())

        fireAt(at(10, 23, 15))
        assertEquals(listOf("t1 ticket alert"), output.drawn)
        // Then once more, at departure, to say "Left at".
        assertEquals(departAt, output.alarms["t1"])
    }

    @Test
    fun `a show comes 30 minutes before, or 40 without exact alarms`() {
        val show = journey().copy(train = false, show = "bookMyShow")
        keeper.sync(listOf(show))
        assertEquals(at(10, 23, 0), output.alarms["t1"])
        fireAt(at(10, 23, 0))
        assertEquals(listOf("t1 ticket alert"), output.drawn)
        assertEquals(departAt, output.alarms["t1"])

        store.records.clear()
        now = at(10, 12, 0)
        exact = false
        keeper.sync(listOf(show))
        assertEquals(at(10, 22, 50), output.alarms["t1"])
    }

    @Test
    fun `at departure the ticket says it left, quietly, and stays`() {
        keeper.sync(listOf(journey()))
        fireAt(at(10, 23, 15))
        fireAt(departAt)
        assertEquals("t1 ticket left quiet", output.drawn.last())
        assertNull(output.alarms["t1"])
        assertTrue("t1" in output.showing())

        // Hours later, nothing takes it away by the clock.
        fireAt(at(11, 9, 0))
        assertTrue("t1" in output.showing())
        assertEquals(Stage.SHOWN, store.records.single().ticket)
    }

    @Test
    fun `without exact alarms it comes 10 minutes earlier`() {
        exact = false
        keeper.sync(listOf(journey()))
        assertEquals(at(10, 23, 5), output.alarms["t1"])
        assertEquals(false, output.exactAlarms["t1"])
    }

    @Test
    fun `a reminder kept from before it was removed is dropped`() {
        store.records += journey().copy(reminder = Stage.WAITING, ticket = Stage.WAITING)
        fireAt(at(10, 21, 30))
        assertTrue(output.drawn.isEmpty())
        assertEquals(Stage.GONE, store.records.single().reminder)
        assertEquals(at(10, 23, 15), output.alarms["t1"])
    }

    @Test
    fun `a notification whose time has passed when the ticket is added is skipped`() {
        now = at(10, 22, 0)
        keeper.sync(listOf(journey()))
        assertTrue(output.drawn.isEmpty())
        assertEquals(at(10, 23, 15), output.alarms["t1"])

        // Added after the ticket's time: neither comes.
        store.records.clear()
        output.alarms.clear()
        now = at(10, 23, 20)
        keeper.sync(listOf(journey()))
        assertTrue(output.drawn.isEmpty())
        assertTrue(store.records.isEmpty())
        assertNull(output.alarms["t1"])
    }

    @Test
    fun `Done takes the ticket away for good, even if Dart sends it again`() {
        keeper.sync(listOf(journey()))
        fireAt(at(10, 23, 15))
        keeper.done("t1")
        assertFalse("t1" in output.showing())
        assertNull(output.alarms["t1"])

        keeper.sync(listOf(journey(version = "v2")))
        fireAt(departAt)
        assertFalse("t1" in output.showing())
    }

    @Test
    fun `a ticket swiped away stays gone`() {
        keeper.sync(listOf(journey()))
        fireAt(at(10, 23, 15))
        output.swipe("t1")
        fireAt(departAt)
        assertFalse("t1" in output.showing())
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `after a restart the ticket is put back quietly`() {
        keeper.sync(listOf(journey()))
        fireAt(at(10, 23, 15))
        // The phone restarts: nothing is showing, and the boot count moves on.
        output.clearAll()
        boot = 2
        fireAt(at(10, 23, 20))
        assertEquals("t1 ticket quiet", output.drawn.last())
        assertTrue("t1" in output.showing())
        assertEquals(departAt, output.alarms["t1"])
    }

    @Test
    fun `a stage due while the phone was off comes when it is back`() {
        keeper.sync(listOf(journey()))
        output.alarms.clear()
        boot = 2
        fireAt(at(10, 23, 20))
        assertEquals(listOf("t1 ticket alert"), output.drawn)
    }

    @Test
    fun `a new departure time works the ticket out again`() {
        keeper.sync(listOf(journey()))
        fireAt(at(10, 23, 15))
        // Delayed to 23:50 while the ticket shows.
        now = at(10, 23, 20)
        keeper.sync(listOf(journey(minute = 23 * 60 + 50, version = "v2")))
        assertFalse("t1" in output.showing())
        // The ticket comes again, 15 minutes before the new time.
        assertEquals(at(10, 23, 35), output.alarms["t1"])
    }

    @Test
    fun `a change to what it shows is drawn again quietly`() {
        keeper.sync(listOf(journey()))
        fireAt(at(10, 23, 15))
        now = at(10, 23, 18)
        keeper.sync(listOf(journey(version = "v2")))
        assertEquals("t1 ticket quiet", output.drawn.last())
    }

    @Test
    fun `a deleted ticket loses its notification and alarm`() {
        keeper.sync(listOf(journey(), journey(id = "t2")))
        fireAt(at(10, 23, 15))
        keeper.sync(listOf(journey(id = "t2")))
        assertFalse("t1" in output.showing())
        assertNull(output.alarms["t1"])
        assertTrue("t2" in output.showing())
        assertEquals(listOf("t2"), store.records.map { it.tripId })
    }

    @Test
    fun `the schedule is read back the same`() {
        val record = journey().copy(reminder = Stage.GONE, ticket = Stage.SHOWN, shownBoot = 4, drawnLeft = true)
        val noReference = journey(id = "t2").copy(reference = null, cells = emptyList())
        val bus = journey(id = "t3").copy(train = false, conductor = "9000000001")
        val show = journey(id = "t4").copy(train = false, show = "district")
        val text = JourneyRecord.listToJson(listOf(record, noReference, bus, show))
        assertEquals(listOf(record, noReference, bus, show), JourneyRecord.listFromJson(text))
        // What an older Loopd kept has no "show".
        assertFalse(record.toJson().has("show"))
        assertEquals(emptyList<JourneyRecord>(), JourneyRecord.listFromJson(null))
    }

    private class FakeStore : JourneyStore {
        val records = mutableListOf<JourneyRecord>()
        override fun load() = records.toList()
        override fun save(records: List<JourneyRecord>) {
            this.records.clear()
            this.records += records
        }
    }

    private class FakeOutput : JourneyOutput {
        private val shown = mutableSetOf<String>()
        val drawn = mutableListOf<String>()
        val alarms = mutableMapOf<String, Long>()
        val exactAlarms = mutableMapOf<String, Boolean>()

        fun swipe(tripId: String) = shown.remove(tripId)
        fun clearAll() = shown.clear()

        override fun showing() = shown.toSet()
        override fun draw(record: JourneyRecord, departAt: Long, left: Boolean, alert: Boolean) {
            shown += record.tripId
            val what = if (record.ticket == Stage.SHOWN) "ticket" else "reminder"
            drawn += listOfNotNull(record.tripId, what, "left".takeIf { left }, if (alert) "alert" else "quiet")
                .joinToString(" ")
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
