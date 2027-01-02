package com.pursoth.loopd.background

import android.content.Context
import android.os.Process
import android.os.SystemClock
import androidx.work.WorkInfo
import androidx.work.WorkManager
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

/**
 * Closes Loopd's process when it was started only for background work and
 * that work is done (ADR 0013).
 *
 * HiOS freezes a Loopd that stays in memory with no screen, and a frozen
 * Loopd never hears of a new SMS. A Loopd that is not running is started
 * again by the next SMS, so it is better gone than frozen.
 *
 * It never closes a process in which a Loopd screen was opened. Every event
 * that starts work ([poke]) moves the check later, and work that is still
 * waiting starts Loopd again when it is due.
 */
object IdleExit {
    /**
     * How long nothing must happen before Loopd closes. HiOS froze a Loopd
     * started by an SMS about 1 s after its work ended (3 Dec 2026).
     */
    const val QUIET_MILLIS = 1_000L

    /** Checks while work is still running, before giving up and staying. */
    const val MAX_WAITS = 60

    enum class Decision {
        /** Close the process now. */
        EXIT,

        /** Work is running or just started: check again later. */
        WAIT,

        /** A screen was opened: never close this process. */
        STAY,
    }

    /**
     * What to do. [busyJobs] counts background jobs that are running or due
     * now; [writerFree] is false while an engine holds the [WriterGate].
     */
    fun decide(screenOpened: Boolean, writerFree: Boolean, busyJobs: Int, quietMillis: Long): Decision = when {
        screenOpened -> Decision.STAY
        !writerFree || busyJobs > 0 || quietMillis < QUIET_MILLIS -> Decision.WAIT
        else -> Decision.EXIT
    }

    /**
     * True for a job that keeps Loopd busy: running, waiting for the job
     * before it, or due within [soonMillis] of [nowMillis].
     */
    fun isBusy(state: WorkInfo.State, nextRunMillis: Long, nowMillis: Long, soonMillis: Long = QUIET_MILLIS): Boolean =
        when (state) {
            WorkInfo.State.RUNNING, WorkInfo.State.BLOCKED -> true
            WorkInfo.State.ENQUEUED -> nextRunMillis <= nowMillis + soonMillis
            else -> false
        }

    private val lock = Any()
    private val timer = Executors.newSingleThreadScheduledExecutor { Thread(it, "loopd-idle-exit").apply { isDaemon = true } }
    private var screenOpened = false
    private var lastEvent = 0L
    private var pending: ScheduledFuture<*>? = null
    private var waits = 0

    /** The alarm screen is open: stay until it closes, then close as usual. */
    @Volatile
    var ringing = false

    /** A Loopd screen was opened: this process stays until Android ends it. */
    fun markScreenOpened() = synchronized(lock) {
        screenOpened = true
        pending?.cancel(false)
        pending = null
    }

    /** Something started or ended (an SMS, a button, a job): check again once it is quiet. */
    fun poke(context: Context) = synchronized(lock) {
        if (screenOpened) return
        lastEvent = SystemClock.elapsedRealtime()
        waits = 0
        schedule(context.applicationContext)
    }

    private fun schedule(context: Context) {
        pending?.cancel(false)
        pending = timer.schedule({ check(context) }, QUIET_MILLIS, TimeUnit.MILLISECONDS)
    }

    private fun check(context: Context) {
        val runtime = BackgroundRuntime.get(context)
        val busy = try {
            val now = System.currentTimeMillis()
            WorkManager.getInstance(context).getWorkInfosByTag(BackgroundJobWorker.TAG).get()
                .count { isBusy(it.state, it.nextScheduleTimeMillis, now) }
        } catch (e: Exception) {
            // Unsure what is running: stay, as before this check existed.
            runtime.log.add("idle_check_failed error=${e.javaClass.simpleName}")
            return
        }
        synchronized(lock) {
            if (ringing) waits = 0
            val quiet = SystemClock.elapsedRealtime() - lastEvent
            when (decide(screenOpened, runtime.gate.holder == WriterGate.Holder.Free && !ringing, busy, quiet)) {
                Decision.STAY -> return
                Decision.WAIT -> {
                    if (++waits <= MAX_WAITS) schedule(context) else runtime.log.add("idle_exit_skipped busy_jobs=$busy")
                    return
                }
                Decision.EXIT -> runtime.log.add("idle_exit quiet_s=${TimeUnit.MILLISECONDS.toSeconds(quiet)}")
            }
        }
        Process.killProcess(Process.myPid())
    }
}
