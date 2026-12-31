package com.pursoth.loopd.icon

import android.content.Context
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.pursoth.loopd.background.IdleExit
import java.util.concurrent.TimeUnit

/** Looks at the day every few hours, and changes Loopd's icon when it is due. */
class FestivalIconWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        FestivalIcons.update(applicationContext)
        IdleExit.poke(applicationContext)
        return Result.success()
    }

    companion object {
        fun schedule(context: Context) {
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                "festival-icon",
                ExistingPeriodicWorkPolicy.KEEP,
                PeriodicWorkRequest.Builder(FestivalIconWorker::class.java, 2, TimeUnit.HOURS).build(),
            )
        }
    }
}
