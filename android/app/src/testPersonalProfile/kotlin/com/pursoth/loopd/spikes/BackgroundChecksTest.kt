package com.pursoth.loopd.spikes

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class BackgroundChecksTest {
    private val zone = ZoneId.of("Asia/Kolkata")

    private fun at(day: Int, hour: Int, minute: Int = 0) = LocalDateTime.of(2027, 1, day, hour, minute).atZone(zone)
    private fun millis(day: Int, hour: Int, minute: Int = 0) = at(day, hour, minute).toInstant().toEpochMilli()

    private val slots = BackgroundChecks.slots(at(4, 18, 30))

    @Test
    fun `twelve checks over three whole days, from the next 9 am`() {
        assertEquals(12, slots.size)
        assertEquals(millis(5, 9), slots.first())
        assertEquals(millis(5, 13), slots[1])
        assertEquals(millis(7, 21), slots.last())
        // Started before 9 am, today counts.
        assertEquals(millis(4, 9), BackgroundChecks.slots(at(4, 8, 59)).first())
    }

    @Test
    fun `the plan and the runs are read back, and the first run counts`() {
        val lines = listOf("start ${slots.first()}", "0 ${millis(5, 9, 4)}", "0 ${millis(5, 9, 30)}", "torn", "1 ${millis(5, 15)}")
        assertEquals(slots, BackgroundChecks.plannedFrom(lines, zone))
        assertEquals(mapOf(0 to millis(5, 9, 4), 1 to millis(5, 15)), BackgroundChecks.runsFrom(lines))
        assertNull(BackgroundChecks.plannedFrom(emptyList(), zone))
    }

    private fun overall(runs: Map<Int, Long>, now: Long) = BackgroundChecks.summary(slots, runs, now, zone).last()

    @Test
    fun `three of four within an hour each day pass, and one late day fails`() {
        val end = millis(8, 9)
        val onTime = slots.indices.associateWith { slots[it] + 60 * 60_000L }
        assertEquals("Checks overall: PASS", overall(onTime - listOf(0, 5, 10), end))
        assertEquals("Checks overall: FAIL", overall(onTime - listOf(4, 5), end))
        // A minute more than an hour is late.
        val late = onTime + listOf(4, 5).associateWith { slots[it] + 61 * 60_000L }
        assertEquals("Checks overall: FAIL", overall(late, end))
    }

    @Test
    fun `before the end it is not finished, unless a day is already lost`() {
        assertEquals("Checks overall: not finished", overall(emptyMap(), millis(5, 9, 30)))
        assertEquals("Checks overall: FAIL", overall(emptyMap(), millis(5, 14, 1)))
        val lines = BackgroundChecks.summary(slots, mapOf(0 to millis(5, 9, 4)), millis(5, 14), zone)
        assertEquals("Day 1: 1 of 4 within 1 hour · not finished", lines.first())
        assertEquals("  Tue 5 Jan 09:00: ran Tue 5 Jan 09:04, 4 min late", lines[1])
        assertTrue(lines[2].endsWith("has not run"))
        assertTrue(lines[3].endsWith("still to come"))
    }

    @Test
    fun `payment SMS delays are counted in their window only`() {
        fun line(stamp: String, delay: Int, money: Boolean) =
            "$stamp sms_received sender=HDFCBK parts=1 chars=90 delay_s=$delay locked=true money=$money"
        val log = listOf(
            line("2027-01-04 10:00:00", 9, true),
            line("2027-01-05 10:00:00", 3, true),
            line("2027-01-05 11:00:00", 2, false),
            line("2027-01-05 12:00:00", 7, true),
        )
        val delays = BackgroundChecks.delays(log, slots.first(), slots.last(), zone)
        assertEquals(listOf(3L, 7L), delays)
        assertEquals("2 heard at once, 3 in the inbox · usually 5 s, slowest 7 s", BackgroundChecks.smsLine(3, delays))
        assertEquals("0 heard at once, 0 in the inbox", BackgroundChecks.smsLine(0, emptyList()))
    }
}
