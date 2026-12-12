package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import com.pursoth.loopd.background.BackgroundJobWorker
import com.pursoth.loopd.usage.UsageReader

/**
 * Pigeon host implementation of [UsageApi]: screen time (proposal section 9,
 * ADR 0020). Both builds have it; usage access is switched on by the owner
 * in Android's Usage access list.
 */
class UsageApiImpl private constructor(private val context: Context) : UsageApi {
    private val reader = UsageReader(context)
    private var activity: Activity? = null

    fun attach(activity: Activity?) {
        this.activity = activity
    }

    override fun hasAccess(): Boolean = reader.hasAccess()

    override fun openUsageAccess() {
        val own = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, Uri.fromParts("package", context.packageName, null))
        try {
            start(own)
        } catch (_: ActivityNotFoundException) {
            // This phone has no page for one app: open the whole list.
            start(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
        }
    }

    override fun openAppInfo() {
        start(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)))
    }

    override fun read(days: Long): UsageReport = reader.read(days.toInt().coerceIn(1, 31))

    override fun appInfo(packages: List<String>, iconPx: Long): List<UsageAppInfo> =
        reader.appInfo(packages, iconPx.toInt())

    override fun keepDailySave(on: Boolean) {
        if (on) BackgroundJobWorker.enqueueDaily(context, DAILY_KIND)
        else BackgroundJobWorker.cancel(context, DAILY_KIND)
    }

    private fun start(intent: Intent) {
        val host = activity
        if (host != null) {
            host.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    companion object {
        /** The Dart job that saves the finished days (`WellbeingDailyJob.jobKind`). */
        const val DAILY_KIND = "wellbeing.daily"

        @Volatile
        private var instance: UsageApiImpl? = null

        fun shared(context: Context): UsageApiImpl =
            instance ?: synchronized(this) {
                instance ?: UsageApiImpl(context.applicationContext).also { instance = it }
            }
    }
}
