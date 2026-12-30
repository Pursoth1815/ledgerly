package com.pursoth.loopd.background

import android.app.KeyguardManager
import android.content.Context
import android.os.PowerManager
import android.os.SystemClock
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.Data
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.OutOfQuotaPolicy
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.withContext
import java.util.concurrent.TimeUnit

/**
 * Runs one Dart background job (ADR 0013).
 *
 * The job runs in the app's own engine when that engine holds the
 * [WriterGate], and otherwise in the headless engine. A job that stops
 * because the app took the gate continues in the app's engine. A job that
 * Android stops (time limit, battery, restart) is retried, and the Dart job
 * continues from its last checkpoint.
 *
 * When the work ends, a Loopd started only for it closes ([IdleExit]).
 */
class BackgroundJobWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val kind = inputData.getString(KEY_KIND) ?: return Result.failure()
        val runtime = BackgroundRuntime.get(applicationContext)
        val runId = id.toString()
        val started = SystemClock.elapsedRealtime()
        val part = BackgroundRunLog.partOf(kind)
        val tag = "kind=$kind run=${runId.take(8)} attempt=$runAttemptCount"
        val notBefore = inputData.getLong(KEY_NOT_BEFORE, 0)
        val late = if (notBefore > 0) " late_s=${(System.currentTimeMillis() - notBefore) / 1000}" else ""
        runtime.log.add("job_start $tag locked=${isDeviceLocked()} screen_on=${isScreenOn()}$late", part)
        IdleExit.poke(applicationContext)

        var engineName = "none"
        fun took() = "took_s=${(SystemClock.elapsedRealtime() - started) / 1000}"
        fun end(result: Result, outcome: String): Result {
            runtime.log.add("job_end $tag engine=$engineName $outcome ${took()}", part)
            return result
        }

        try {
            repeat(MAX_HANDOVERS + 1) {
                val claim = runtime.gate.claimForBackground(runtime.headless)
                val lease = if (claim == WriterGate.Claim.Acquired) {
                    try {
                        runtime.headless.open()
                    } catch (e: EngineStartException) {
                        return end(Result.retry(), "outcome=retry reason=${e.code}")
                    }
                } else {
                    null
                }
                val engine = lease?.engine
                    ?: (claim as? WriterGate.Claim.UseApp)?.engine
                    ?: runtime.gate.awaitApp(APP_WAIT_MILLIS)
                    ?: return end(Result.retry(), "outcome=retry reason=app_not_ready")
                engineName = engine.name

                val result = try {
                    engine.run(runId, kind, runAttemptCount, inputData.getString(KEY_PAYLOAD))
                } finally {
                    if (lease != null) withContext(NonCancellable) { runtime.headless.close(lease) }
                }
                when (result.outcome) {
                    Outcome.DONE -> return end(Result.success(), "outcome=done ${result.detail}")
                    Outcome.FAILED -> return end(Result.failure(), "outcome=failed ${result.detail}")
                    Outcome.STOPPED -> {
                        if (!runtime.gate.appWantsWriter) {
                            return end(Result.retry(), "outcome=stopped ${result.detail}")
                        }
                        runtime.log.add("handover $tag from=$engineName ${result.detail}", part)
                    }
                }
            }
            return end(Result.retry(), "outcome=retry reason=too_many_handovers")
        } catch (e: CancellationException) {
            runtime.log.add("stopped_by_android $tag engine=$engineName reason=${stopReasonName(stopReason)} ${took()}", part)
            throw e
        } finally {
            // Close Loopd if it was started only for this work (IdleExit).
            IdleExit.poke(applicationContext)
        }
    }

    private fun isDeviceLocked(): Boolean =
        applicationContext.getSystemService(KeyguardManager::class.java)?.isDeviceLocked ?: false

    private fun isScreenOn(): Boolean =
        applicationContext.getSystemService(PowerManager::class.java)?.isInteractive ?: false

    companion object {
        private const val KEY_KIND = "kind"
        private const val KEY_NOT_BEFORE = "not_before"
        private const val KEY_PAYLOAD = "payload"
        private const val MAX_HANDOVERS = 3
        private const val APP_WAIT_MILLIS = 30_000L
        const val TAG = "loopd.background"

        /**
         * Schedules the Dart job [kind] to run after [delayMillis], replacing
         * any unfinished work with the same [uniqueName], or, with
         * [afterExisting], running after it instead.
         *
         * [payload] is what the job is about: ids and codes only, because
         * WorkManager keeps it unencrypted.
         *
         * [expedited] work starts at once and may run while the phone sleeps
         * (Doze); it is for work started by an event, such as an SMS arriving
         * or a notification action, and cannot be delayed. Normal work waits
         * for Android's maintenance windows while the phone sleeps (measured
         * in Phase 0B).
         */
        fun enqueue(
            context: Context,
            kind: String,
            delayMillis: Long = 0,
            uniqueName: String = kind,
            expedited: Boolean = false,
            payload: String? = null,
            afterExisting: Boolean = false,
        ) {
            require(!expedited || delayMillis == 0L) { "Expedited work cannot be delayed" }
            val input = Data.Builder()
                .putString(KEY_KIND, kind)
                .putLong(KEY_NOT_BEFORE, System.currentTimeMillis() + delayMillis)
                .putString(KEY_PAYLOAD, payload)
                .build()
            val builder = OneTimeWorkRequest.Builder(BackgroundJobWorker::class.java)
                .setInputData(input)
                .setBackoffCriteria(BackoffPolicy.LINEAR, 30, TimeUnit.SECONDS)
                .addTag(TAG)
            if (expedited) {
                // Out of quota, it still runs, as normal work.
                builder.setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
            } else {
                builder.setInitialDelay(delayMillis, TimeUnit.MILLISECONDS)
            }
            val request = builder.build()
            val policy = if (afterExisting) ExistingWorkPolicy.APPEND_OR_REPLACE else ExistingWorkPolicy.REPLACE
            WorkManager.getInstance(context).enqueueUniqueWork(uniqueName, policy, request)
        }

        /**
         * Schedules the Dart job [kind] about once a day, kept across
         * restarts by WorkManager; scheduling it again keeps the existing
         * schedule. With [requiresCharging], it runs only while the phone is
         * charging, and Android stops it when the charger is unplugged (it
         * is retried, and carries on, once charging again). Normal work, so
         * it waits for Android's maintenance windows (ADR 0011, 0013).
         */
        fun enqueueDaily(context: Context, kind: String, uniqueName: String = kind, requiresCharging: Boolean = false) {
            val input = Data.Builder().putString(KEY_KIND, kind).build()
            val request = PeriodicWorkRequest.Builder(BackgroundJobWorker::class.java, 1, TimeUnit.DAYS)
                .setInputData(input)
                .setConstraints(Constraints.Builder().setRequiresCharging(requiresCharging).build())
                .setBackoffCriteria(BackoffPolicy.LINEAR, 30, TimeUnit.SECONDS)
                .addTag(TAG)
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(uniqueName, ExistingPeriodicWorkPolicy.KEEP, request)
        }

        /** Cancels the work scheduled under [uniqueName]. */
        fun cancel(context: Context, uniqueName: String) {
            WorkManager.getInstance(context).cancelUniqueWork(uniqueName)
        }

        fun stopReasonName(reason: Int): String = when (reason) {
            WorkInfo.STOP_REASON_CANCELLED_BY_APP -> "cancelled_by_app"
            WorkInfo.STOP_REASON_PREEMPT -> "preempt"
            WorkInfo.STOP_REASON_TIMEOUT -> "timeout"
            WorkInfo.STOP_REASON_DEVICE_STATE -> "device_state"
            WorkInfo.STOP_REASON_QUOTA -> "quota"
            WorkInfo.STOP_REASON_BACKGROUND_RESTRICTION -> "background_restriction"
            WorkInfo.STOP_REASON_APP_STANDBY -> "app_standby"
            WorkInfo.STOP_REASON_USER -> "user"
            WorkInfo.STOP_REASON_CONSTRAINT_CHARGING -> "not_charging"
            WorkInfo.STOP_REASON_SYSTEM_PROCESSING -> "system_processing"
            else -> "code_$reason"
        }
    }
}
