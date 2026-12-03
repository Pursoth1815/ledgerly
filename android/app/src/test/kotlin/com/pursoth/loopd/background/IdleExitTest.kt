package com.pursoth.loopd.background

import androidx.work.WorkInfo
import com.pursoth.loopd.background.IdleExit.Decision
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class IdleExitTest {
    private val quiet = IdleExit.QUIET_MILLIS

    @Test
    fun closesOnceBackgroundWorkIsDoneAndItIsQuiet() {
        assertEquals(Decision.EXIT, IdleExit.decide(screenOpened = false, writerFree = true, busyJobs = 0, quietMillis = quiet))
    }

    @Test
    fun neverClosesAfterAScreenWasOpened() {
        assertEquals(Decision.STAY, IdleExit.decide(screenOpened = true, writerFree = true, busyJobs = 0, quietMillis = quiet))
        assertEquals(Decision.STAY, IdleExit.decide(screenOpened = true, writerFree = false, busyJobs = 2, quietMillis = 0))
    }

    @Test
    fun waitsWhileWorkIsRunningOrJustStarted() {
        // A job is still running or due.
        assertEquals(Decision.WAIT, IdleExit.decide(screenOpened = false, writerFree = true, busyJobs = 1, quietMillis = quiet))
        // The headless engine still writes the database.
        assertEquals(Decision.WAIT, IdleExit.decide(screenOpened = false, writerFree = false, busyJobs = 0, quietMillis = quiet))
        // Another SMS or button tap came a moment ago.
        assertEquals(Decision.WAIT, IdleExit.decide(screenOpened = false, writerFree = true, busyJobs = 0, quietMillis = quiet - 1))
    }

    @Test
    fun runningWaitingAndDueJobsKeepLoopdBusy() {
        val now = 1_000_000L
        assertTrue(IdleExit.isBusy(WorkInfo.State.RUNNING, Long.MAX_VALUE, now))
        // Runs after the job before it, such as a second tap on one payment.
        assertTrue(IdleExit.isBusy(WorkInfo.State.BLOCKED, Long.MAX_VALUE, now))
        assertTrue(IdleExit.isBusy(WorkInfo.State.ENQUEUED, now, now))
        assertTrue(IdleExit.isBusy(WorkInfo.State.ENQUEUED, now + quiet, now))
    }

    @Test
    fun laterAndFinishedJobsDoNot() {
        val now = 1_000_000L
        // Android starts Loopd again when it is due.
        assertFalse(IdleExit.isBusy(WorkInfo.State.ENQUEUED, now + quiet + 1, now))
        assertFalse(IdleExit.isBusy(WorkInfo.State.SUCCEEDED, 0, now))
        assertFalse(IdleExit.isBusy(WorkInfo.State.FAILED, 0, now))
        assertFalse(IdleExit.isBusy(WorkInfo.State.CANCELLED, 0, now))
    }
}
