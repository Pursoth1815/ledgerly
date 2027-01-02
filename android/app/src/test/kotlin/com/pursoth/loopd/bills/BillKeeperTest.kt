package com.pursoth.loopd.bills

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** A card's due-day notification (mockup A8), on a fake clock. Made-up card and amounts. */
class BillKeeperTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    private fun at(day: Int, hour: Int, minute: Int) =
        LocalDateTime.of(2026, 12, day, hour, minute).atZone(zone).toInstant().toEpochMilli()

    private var now = at(10, 12, 0)
    private var exact = true
    private var boot = 1
    private val store = FakeStore()
    private val output = FakeOutput()
    private val keeper = BillKeeper(store, output, { now }, { zone }, { exact }, { boot })

    private fun bill(id: String = "kiwi", date: String = "2026-12-18", title: String = "Kiwi bill is due today · ₹11,740") =
        BillRecord(
            accountId = id,
            date = date,
            minute = 9 * 60,
            title = title,
            text = "Your expenses on YES BANK ••4417 from 18 Nov to 17 Dec. Pay it in your bank or card app.",
            version = title,
        )

    private fun fireAt(time: Long) {
        now = time
        keeper.refresh()
    }

    @Test
    fun `it comes once, at 9 am on the due date, with an alarm clock`() {
        keeper.sync(listOf(bill()))
        assertEquals(at(18, 9, 0), output.alarms["kiwi"])
        assertEquals(true, output.exactAlarms["kiwi"])
        assertTrue(output.drawn.isEmpty())

        fireAt(at(18, 9, 0))
        assertEquals(listOf("kiwi alert"), output.drawn)
        // Then only an ordinary alarm, to take it away at midnight.
        assertEquals(at(19, 0, 0), output.alarms["kiwi"])
        assertEquals(false, output.exactAlarms["kiwi"])

        fireAt(at(19, 0, 0))
        assertFalse("kiwi" in output.showing())
        assertNull(output.alarms["kiwi"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `snoozed it rings again, and stopped it stays gone`() {
        keeper.sync(listOf(bill()))
        fireAt(at(18, 9, 0))
        keeper.snooze("kiwi", at(18, 9, 10))
        assertFalse("kiwi" in output.showing())
        assertEquals(at(18, 9, 10), output.alarms["kiwi"])
        // Sent again by Dart meanwhile, it still waits.
        keeper.sync(listOf(bill()))
        assertEquals(at(18, 9, 10), output.alarms["kiwi"])
        fireAt(at(18, 9, 10))
        assertEquals(listOf("kiwi alert", "kiwi alert"), output.drawn)
        assertNull(store.records.single().snoozedUntil)

        keeper.stop("kiwi")
        assertFalse("kiwi" in output.showing())
        keeper.sync(listOf(bill()))
        fireAt(at(18, 11, 0))
        assertEquals(2, output.drawn.size)
    }

    @Test
    fun `its alarm over, its own notification is drawn quietly, unless it was stopped`() {
        keeper.sync(listOf(bill()))
        fireAt(at(18, 9, 0))
        now = at(18, 9, 1)
        keeper.redraw("kiwi")
        assertEquals(listOf("kiwi alert", "kiwi quiet"), output.drawn)
        keeper.stop("kiwi")
        keeper.redraw("kiwi")
        assertEquals(2, output.drawn.size)
    }

    @Test
    fun `without exact alarms it comes 10 minutes earlier`() {
        exact = false
        keeper.sync(listOf(bill()))
        assertEquals(at(18, 8, 50), output.alarms["kiwi"])
    }

    @Test
    fun `a bill paid or left out is taken away, alarm and all`() {
        keeper.sync(listOf(bill()))
        fireAt(at(18, 9, 0))
        keeper.sync(emptyList())
        assertFalse("kiwi" in output.showing())
        assertNull(output.alarms["kiwi"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `a new total is drawn again quietly, and one that has not come yet just waits`() {
        keeper.sync(listOf(bill()))
        keeper.sync(listOf(bill(title = "Kiwi bill is due today · ₹12,000")))
        assertTrue(output.drawn.isEmpty())
        assertEquals("Kiwi bill is due today · ₹12,000", store.records.single().title)

        fireAt(at(18, 9, 0))
        keeper.sync(listOf(bill(title = "Kiwi bill is due today · ₹2,080 left")))
        assertEquals(listOf("kiwi alert", "kiwi quiet"), output.drawn)
    }

    @Test
    fun `one sent after its time is skipped`() {
        now = at(18, 10, 0)
        keeper.sync(listOf(bill()))
        assertTrue(output.drawn.isEmpty())
        assertNull(output.alarms["kiwi"])
    }

    @Test
    fun `swiped away it stays gone, even when the same bill is sent again`() {
        keeper.sync(listOf(bill()))
        fireAt(at(18, 9, 0))
        output.swipe("kiwi")
        keeper.swiped("kiwi")
        keeper.sync(listOf(bill()))
        fireAt(at(18, 11, 0))
        assertEquals(listOf("kiwi alert"), output.drawn)
    }

    @Test
    fun `after a restart, what was showing is put back quietly`() {
        keeper.sync(listOf(bill()))
        fireAt(at(18, 9, 0))
        output.clearAll()
        boot = 2
        fireAt(at(18, 9, 30))
        assertEquals(listOf("kiwi alert", "kiwi quiet"), output.drawn)
    }

    @Test
    fun `missed while the phone was off, it still comes that day`() {
        keeper.sync(listOf(bill()))
        boot = 2
        fireAt(at(18, 14, 0))
        assertEquals(listOf("kiwi alert"), output.drawn)
    }

    @Test
    fun `missed all day, it does not come the next day`() {
        keeper.sync(listOf(bill()))
        boot = 2
        fireAt(at(19, 8, 0))
        assertTrue(output.drawn.isEmpty())
        assertNull(output.alarms["kiwi"])
        assertTrue(store.records.isEmpty())
    }

    @Test
    fun `the next month's bill replaces this one`() {
        keeper.sync(listOf(bill()))
        fireAt(at(18, 9, 0))
        now = at(19, 10, 0)
        keeper.sync(listOf(bill(date = "2027-01-18")))
        assertFalse("kiwi" in output.showing())
        assertEquals("2027-01-18", store.records.single().date)
    }

    @Test
    fun `each card has its own`() {
        keeper.sync(listOf(bill(), bill(id = "amber", date = "2026-12-20")))
        assertEquals(at(18, 9, 0), output.alarms["kiwi"])
        assertEquals(at(20, 9, 0), output.alarms["amber"])
    }

    @Test
    fun `it is kept as JSON`() {
        val record = bill().copy(shownBoot = 3)
        assertEquals(listOf(record), BillRecord.listFromJson(BillRecord.listToJson(listOf(record))))
        assertTrue(BillRecord.listFromJson(null).isEmpty())
    }

    private class FakeStore : BillStore {
        val records = mutableListOf<BillRecord>()
        override fun load() = records.toList()
        override fun save(records: List<BillRecord>) {
            this.records.clear()
            this.records += records
        }
    }

    private class FakeOutput : BillOutput {
        private val shown = mutableSetOf<String>()
        val drawn = mutableListOf<String>()
        val alarms = mutableMapOf<String, Long>()
        val exactAlarms = mutableMapOf<String, Boolean>()

        fun swipe(accountId: String) = shown.remove(accountId)
        fun clearAll() = shown.clear()

        override fun showing() = shown.toSet()
        override fun draw(record: BillRecord, alert: Boolean) {
            shown += record.accountId
            drawn += "${record.accountId} ${if (alert) "alert" else "quiet"}"
        }
        override fun remove(accountId: String) {
            shown -= accountId
        }
        override fun setAlarm(accountId: String, at: Long, exact: Boolean) {
            alarms[accountId] = at
            exactAlarms[accountId] = exact
        }
        override fun cancelAlarm(accountId: String) {
            alarms -= accountId
        }
    }
}
