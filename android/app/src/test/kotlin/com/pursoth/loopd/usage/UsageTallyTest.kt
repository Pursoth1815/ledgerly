package com.pursoth.loopd.usage

import com.pursoth.loopd.usage.UsageEventLite.Kind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Screen time from usage events (ADR 0020). Made-up apps; days start at 0 and 24 h. */
class UsageTallyTest {
    private val hour = 3_600_000L
    private val minute = 60_000L
    private val day0 = 0L
    private val day1 = 24 * hour

    private val drawer = setOf("app.video", "app.chat", "app.loopd")
    private val homes = setOf("app.home")

    private fun tally(end: Long = day1 + 23 * hour) =
        UsageTally(listOf(day0, day1), end, counted = { it in drawer }, home = { it in homes })

    private fun resumed(at: Long, app: String, screen: String = "Main") = UsageEventLite(at, Kind.RESUMED, app, screen)
    private fun paused(at: Long, app: String, screen: String = "Main") = UsageEventLite(at, Kind.PAUSED, app, screen)
    private fun stopped(at: Long, app: String, screen: String = "Main") = UsageEventLite(at, Kind.STOPPED, app, screen)

    @Test
    fun countsTimeFromResumedToPaused() {
        val t = tally()
        t.add(resumed(day1 + 9 * hour, "app.video"))
        t.add(paused(day1 + 9 * hour + 20 * minute, "app.video"))
        t.add(stopped(day1 + 9 * hour + 21 * minute, "app.video"))
        val today = t.finish()[1]
        assertEquals(20 * minute, today.millis["app.video"])
        assertEquals(20 * minute, today.hours[9])
        assertEquals(1, today.opens["app.video"])
    }

    @Test
    fun splitsTimeAcrossHoursAndMidnight() {
        val t = tally()
        t.add(resumed(day1 - 10 * minute, "app.chat"))
        t.add(paused(day1 + 15 * minute, "app.chat"))
        val (yesterday, today) = t.finish()
        assertEquals(10 * minute, yesterday.millis["app.chat"])
        assertEquals(10 * minute, yesterday.hours[23])
        assertEquals(15 * minute, today.millis["app.chat"])
        assertEquals(15 * minute, today.hours[0])
        // The open belongs to the day it opened on.
        assertEquals(1, yesterday.opens["app.chat"])
        assertNull(today.opens["app.chat"])
    }

    @Test
    fun leavesOutTheHomeScreenAndAppsNotInTheDrawer() {
        val t = tally()
        t.add(resumed(day1 + hour, "app.home"))
        t.add(paused(day1 + 2 * hour, "app.home"))
        t.add(resumed(day1 + 2 * hour, "system.dialog"))
        t.add(paused(day1 + 3 * hour, "system.dialog"))
        val today = t.finish()[1]
        assertEquals(emptyMap<String, Long>(), today.millis)
        assertEquals(0L, today.hours.sum())
    }

    @Test
    fun anOpenIsComingToTheFrontNotMovingBetweenScreens() {
        val t = tally()
        t.add(resumed(day1 + hour, "app.chat", "List"))
        t.add(paused(day1 + hour + minute, "app.chat", "List"))
        t.add(resumed(day1 + hour + minute, "app.chat", "Thread"))
        t.add(paused(day1 + hour + 2 * minute, "app.chat", "Thread"))
        // A system dialog over it does not make the next resume an open.
        t.add(resumed(day1 + hour + 2 * minute, "system.dialog"))
        t.add(paused(day1 + hour + 3 * minute, "system.dialog"))
        t.add(resumed(day1 + hour + 3 * minute, "app.chat", "Thread"))
        t.add(paused(day1 + hour + 4 * minute, "app.chat", "Thread"))
        // Home and back is an open.
        t.add(resumed(day1 + hour + 4 * minute, "app.home"))
        t.add(paused(day1 + hour + 5 * minute, "app.home"))
        t.add(resumed(day1 + hour + 5 * minute, "app.chat", "Thread"))
        t.add(paused(day1 + hour + 6 * minute, "app.chat", "Thread"))
        val today = t.finish()[1]
        assertEquals(2, today.opens["app.chat"])
        assertEquals(4 * minute, today.millis["app.chat"])
    }

    @Test
    fun theScreenGoingOffEndsTheSessionAndTheNextResumeIsAnOpen() {
        val t = tally()
        t.add(resumed(day1 + hour, "app.video"))
        t.add(UsageEventLite(day1 + hour + 30 * minute, Kind.SCREEN_OFF))
        // No pause arrives for the first session.
        t.add(UsageEventLite(day1 + 2 * hour, Kind.UNLOCKED))
        t.add(resumed(day1 + 2 * hour, "app.video"))
        t.add(paused(day1 + 2 * hour + 10 * minute, "app.video"))
        val today = t.finish()[1]
        assertEquals(40 * minute, today.millis["app.video"])
        assertEquals(2, today.opens["app.video"])
        assertEquals(1, today.unlocks)
    }

    @Test
    fun onlyTheLastResumedAppRunsOnToNow() {
        val end = day1 + 10 * hour
        val t = tally(end)
        // A lost pause: this one is not counted on to now.
        t.add(resumed(day1 + 8 * hour, "app.chat"))
        t.add(resumed(day1 + 9 * hour, "app.video"))
        val today = t.finish()[1]
        assertEquals(hour, today.millis["app.video"])
        assertNull(today.millis["app.chat"])
    }

    @Test
    fun anAppOpenBeforeTheFirstDayCountsFromItsMidnight() {
        val t = tally()
        t.add(resumed(day0 - 30 * minute, "app.video"))
        t.add(paused(day0 + 20 * minute, "app.video"))
        val yesterday = t.finish()[0]
        assertEquals(20 * minute, yesterday.millis["app.video"])
        // It opened before the first day, so that open is not counted.
        assertNull(yesterday.opens["app.video"])
    }

    @Test
    fun unlocksAreCountedPerDay() {
        val t = tally()
        t.add(UsageEventLite(day0 + hour, Kind.UNLOCKED))
        t.add(UsageEventLite(day1 + hour, Kind.UNLOCKED))
        t.add(UsageEventLite(day1 + 2 * hour, Kind.UNLOCKED))
        val (yesterday, today) = t.finish()
        assertEquals(1, yesterday.unlocks)
        assertEquals(2, today.unlocks)
    }
}
