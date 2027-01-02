package com.pursoth.loopd.ring

import com.pursoth.loopd.bills.BillRecord
import com.pursoth.loopd.documents.DocumentRecord
import com.pursoth.loopd.journeys.BookByRecord
import com.pursoth.loopd.tasks.TaskRecord
import com.pursoth.loopd.tasks.TaskRules
import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Test

/** What each alarm says (mockup 43). Made-up names, amounts and dates. */
class RingItemTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    private fun at(hour: Int, minute: Int, second: Int = 0) =
        LocalDateTime.of(2027, 1, 8, hour, minute, second).atZone(zone).toInstant().toEpochMilli()

    private fun task(text: String, payment: Boolean = false) =
        TaskRecord("task:t1", "2027-01-08", 18 * 60, if (payment) "Rent" else "Call the plumber", text, "v", payment = payment)

    private fun tatkal(opens: Int = 11 * 60) = BookByRecord(
        tripId = "p1",
        train = true,
        date = "2027-01-08",
        minute = 10 * 60 + 50,
        title = "Book your train to Madurai at 11:00 am",
        kicker = "",
        headline = "",
        route = "",
        cells = emptyList(),
        version = "v",
        opens = opens,
        ask = "Book your Tatkal ticket",
        about = "Chennai to Madurai, Non-AC",
    )

    @Test
    fun `a task says its title, and its time only when that is not now`() {
        val item = RingItem.of(task("Due today at 18:00\nAsk about the tap"), TaskRules(snoozeMinutes = 10), at(18, 0))
        assertEquals("Call the plumber", item.title)
        assertNull(item.below)
        assertEquals("10 min", item.snoozeText)
        assertEquals("Done", item.act)
        val early = RingItem.of(task("Due today at 18:30"), TaskRules(snoozeMinutes = 60), at(18, 0))
        assertEquals("Due today at 18:30", early.below)
        assertEquals("1 hour", early.snoozeText)
    }

    @Test
    fun `on a locked phone nothing tells an amount, the card or the document`() {
        val payment = RingItem.of(task("₹12,000 due today", payment = true), TaskRules(), at(9, 0))
        val bill = RingItem.of(BillRecord("kiwi", "2027-01-08", 690, "Kiwi bill is due today · ₹2,080", "", "v"), at(11, 30))
        val document = RingItem.of(
            DocumentRecord("d1", "2027-01-08", "2027-02-08", 540, "Bike insurance", "8 Feb", "v"),
            at(9, 0),
            zone,
        )
        for (item in listOf(payment, bill, document)) {
            val locked = listOfNotNull(item.title, item.above, item.below, item.opens, item.soon).joinToString(" ")
            for (secret in listOf("₹", "12,000", "Kiwi", "Bike")) assertFalse(locked, secret in locked)
        }
        // The strip, on an unlocked phone, does.
        assertEquals("Rent · ₹12,000 due today", payment.seen)
        assertEquals("Bike insurance expires in 31 days", document.seen)
        assertEquals("Paid", payment.act)
        assertNull(bill.act)
    }

    @Test
    fun `Tatkal counts down to its opening, and Snooze waits for it`() {
        // Alarms can come a few seconds late.
        val item = RingItem.of(tatkal(), at(10, 50, 4), zone)
        assertEquals("11:00 am", item.opens)
        assertEquals("in 10 minutes", item.soon)
        assertEquals("until 11:00", item.snoozeText)
        assertEquals(at(11, 0), item.snoozeAt)
    }

    @Test
    fun `once it is open, Snooze is ten minutes again`() {
        val item = RingItem.of(tatkal(), at(11, 0), zone)
        assertEquals("open now", item.soon)
        assertEquals("10 min", item.snoozeText)
        assertNull(item.snoozeAt)
    }

    @Test
    fun `it is the same after Android hands it back`() {
        val item = RingItem.of(tatkal(), at(10, 50), zone)
        assertEquals(item, RingItem.fromJson(item.toJson()))
        val task = RingItem.of(task("Due today at 18:00"), TaskRules(), at(18, 0))
        assertEquals(task, RingItem.fromJson(task.toJson()))
        assertNull(RingItem.fromJson(null))
        assertNull(RingItem.fromJson("not json"))
    }

    @Test
    fun `the clock reads as the drawings do`() {
        assertEquals("12:05 am", RingItem.clock(5))
        assertEquals("12:00 pm", RingItem.clock(12 * 60))
        assertEquals("6:00 pm", RingItem.clock(18 * 60))
    }
}
