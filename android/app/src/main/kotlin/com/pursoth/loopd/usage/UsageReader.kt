package com.pursoth.loopd.usage

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Process
import android.util.Log
import com.pursoth.loopd.bridge.UsageAppDay
import com.pursoth.loopd.bridge.UsageAppInfo
import com.pursoth.loopd.bridge.UsageDayReport
import com.pursoth.loopd.bridge.UsageReport
import java.io.ByteArrayOutputStream
import java.time.LocalDate
import java.time.ZoneId

/**
 * Reads screen time from Android's usage events (proposal section 9, ADR
 * 0020). Nothing runs in the background: it reads when Loopd asks. Package
 * names and times stay in memory and are handed to Dart; only counts are
 * logged.
 */
class UsageReader(private val context: Context) {
    fun hasAccess(): Boolean {
        val appOps = context.getSystemService(AppOpsManager::class.java)
        val mode = appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun read(days: Int): UsageReport {
        val zone = ZoneId.systemDefault()
        val today = LocalDate.now(zone)
        val now = System.currentTimeMillis()
        val starts = (days - 1 downTo 0).map { today.minusDays(it.toLong()).atStartOfDay(zone).toInstant().toEpochMilli() }
        if (!hasAccess()) return UsageReport(days = starts.map(::emptyDay), firstEventAt = null)

        val began = System.nanoTime()
        val drawer = packagesWith(Intent.CATEGORY_LAUNCHER)
        val homes = packagesWith(Intent.CATEGORY_HOME)
        val tally = UsageTally(starts, now, counted = { it in drawer && it !in homes }, home = { it in homes })
        val usage = context.getSystemService(UsageStatsManager::class.java)
        val events = usage.queryEvents(starts.first() - LOOK_BACK, now)
        val event = UsageEvents.Event()
        var first: Long? = null
        var read = 0
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (first == null) first = event.timeStamp
            read++
            val kind = when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> UsageEventLite.Kind.RESUMED
                UsageEvents.Event.ACTIVITY_PAUSED -> UsageEventLite.Kind.PAUSED
                UsageEvents.Event.ACTIVITY_STOPPED -> UsageEventLite.Kind.STOPPED
                UsageEvents.Event.SCREEN_NON_INTERACTIVE -> UsageEventLite.Kind.SCREEN_OFF
                UsageEvents.Event.DEVICE_SHUTDOWN -> UsageEventLite.Kind.SHUTDOWN
                UsageEvents.Event.KEYGUARD_HIDDEN -> UsageEventLite.Kind.UNLOCKED
                else -> null
            } ?: continue
            tally.add(UsageEventLite(event.timeStamp, kind, event.packageName ?: "", event.className ?: ""))
        }
        val result = tally.finish().map { day ->
            UsageDayReport(
                dayStart = day.dayStart,
                hourMillis = day.hours.toList(),
                unlocks = day.unlocks.toLong(),
                apps = day.millis.map { (app, millis) ->
                    UsageAppDay(packageName = app, millis = millis, opens = (day.opens[app] ?: 0).toLong())
                } + day.opens.filterKeys { it !in day.millis }.map { (app, opens) ->
                    UsageAppDay(packageName = app, millis = 0, opens = opens.toLong())
                },
            )
        }
        Log.i(TAG, "usage_read days=$days events=$read ms=${(System.nanoTime() - began) / 1_000_000}")
        return UsageReport(days = result, firstEventAt = first)
    }

    /** Names and icons of the [packages] still on the phone. */
    fun appInfo(packages: List<String>, iconPx: Int): List<UsageAppInfo> {
        val pm = context.packageManager
        val size = iconPx.coerceIn(16, 512)
        return packages.mapNotNull { app ->
            try {
                val info = pm.getApplicationInfo(app, PackageManager.ApplicationInfoFlags.of(0))
                val icon = runCatching {
                    val drawable = pm.getApplicationIcon(info)
                    val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
                    drawable.setBounds(0, 0, size, size)
                    drawable.draw(Canvas(bitmap))
                    ByteArrayOutputStream().use { out ->
                        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                        bitmap.recycle()
                        out.toByteArray()
                    }
                }.getOrNull()
                UsageAppInfo(packageName = app, label = pm.getApplicationLabel(info).toString(), icon = icon)
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }
        }
    }

    private fun packagesWith(category: String): Set<String> =
        context.packageManager
            .queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(category), PackageManager.ResolveInfoFlags.of(0))
            .map { it.activityInfo.packageName }
            .toSet()

    private fun emptyDay(start: Long) = UsageDayReport(dayStart = start, hourMillis = List(24) { 0L }, unlocks = 0, apps = emptyList())

    private companion object {
        const val TAG = "LoopdUsage"

        /** Reads from a little before the first midnight, so an app already open then counts from midnight. */
        const val LOOK_BACK = 3 * 3_600_000L
    }
}
