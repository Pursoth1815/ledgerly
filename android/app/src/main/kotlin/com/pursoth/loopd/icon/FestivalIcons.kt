package com.pursoth.loopd.icon

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.PackageManager.ComponentEnabledSetting
import android.os.SystemClock
import com.pursoth.loopd.LoopdActivity
import com.pursoth.loopd.background.BackgroundRuntime
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.share.CopyLinks
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId

/** An icon of Loopd: the alias in the manifest that shows it. */
enum class LoopdIcon(val alias: String) {
    EVERYDAY("MainActivity"),
    NEW_YEAR("icon.NewYear"),
    PONGAL("icon.Pongal"),
    INDIA("icon.India"),
    VALENTINES("icon.Valentines"),
    RAMZAN("icon.Ramzan"),
    TAMIL_NEW_YEAR("icon.TamilNewYear"),
    MAY_DAY("icon.MayDay"),
    VINAYAGAR("icon.Vinayagar"),
    TEACHERS("icon.Teachers"),
    AYUDHA_POOJA("icon.AyudhaPooja"),
    DEEPAVALI("icon.Deepavali"),
    HALLOWEEN("icon.Halloween"),
    KARTHIGAI("icon.Karthigai"),
    CHRISTMAS("icon.Christmas"),
}

/**
 * Loopd's icon for the day (owner, 31 Dec 2026, ADR 0026): a festival's on its
 * day, and the everyday one on all others.
 */
object FestivalIcons {
    /** On the same day every year, as month to day. */
    private val fixed = mapOf(
        (1 to 1) to LoopdIcon.NEW_YEAR,
        (1 to 26) to LoopdIcon.INDIA,
        (2 to 14) to LoopdIcon.VALENTINES,
        (5 to 1) to LoopdIcon.MAY_DAY,
        (8 to 15) to LoopdIcon.INDIA,
        (9 to 5) to LoopdIcon.TEACHERS,
        (10 to 31) to LoopdIcon.HALLOWEEN,
        (12 to 25) to LoopdIcon.CHRISTMAS,
    )

    // The sun and the moon set these, so each year is typed in once Tamil
    // Nadu's holiday list is out (2027: G.O. Ms. No. 613, and the panchangam
    // for Karthigai Deepam).
    // shortcut: only 2027, add 2028 when its list is out (October 2027).
    private val moving = mapOf(
        LocalDate.of(2027, 1, 15) to LoopdIcon.PONGAL,
        LocalDate.of(2027, 3, 10) to LoopdIcon.RAMZAN,
        LocalDate.of(2027, 4, 14) to LoopdIcon.TAMIL_NEW_YEAR,
        LocalDate.of(2027, 5, 17) to LoopdIcon.RAMZAN,
        LocalDate.of(2027, 9, 4) to LoopdIcon.VINAYAGAR,
        LocalDate.of(2027, 10, 8) to LoopdIcon.AYUDHA_POOJA,
        LocalDate.of(2027, 10, 28) to LoopdIcon.DEEPAVALI,
        LocalDate.of(2027, 12, 11) to LoopdIcon.KARTHIGAI,
    )

    fun on(day: LocalDate): LoopdIcon =
        moving[day] ?: fixed[day.monthValue to day.dayOfMonth] ?: LoopdIcon.EVERYDAY

    /**
     * The opening screen to play on [day] (ADR 0027), named as in
     * assets/openings: once a day, when Loopd is opened from its icon.
     * A notification or a share opens straight away.
     */
    fun opening(day: LocalDate, lastPlayed: String?, fromIcon: Boolean): String? =
        on(day).takeIf { it != LoopdIcon.EVERYDAY && fromIcon && lastPlayed != day.toString() }?.name?.lowercase()

    /** Android closes Loopd when its icon changes, so never this soon after it was used. */
    private const val AWAY_MILLIS = 10 * 60 * 1000L

    @Volatile
    private var visible = false

    @Volatile
    private var leftAt: Long? = null

    fun onScreen(context: Context, on: Boolean) {
        visible = on
        leftAt = if (on) null else SystemClock.elapsedRealtime()
        if (!on) plan(context)
    }

    /** When to look at the day again; [wake] when HiOS must not hold it back. */
    data class Check(val at: LocalDateTime, val wake: Boolean)

    /**
     * The next look at the day, with [shown] on now: once Loopd was left alone
     * long enough when a change is due, else at midnight when tomorrow has
     * another icon. Going back to the everyday one can wait until Loopd wakes.
     */
    fun nextCheck(now: LocalDateTime, shown: LoopdIcon): Check? {
        val tomorrow = now.toLocalDate().plusDays(1)
        return when {
            on(now.toLocalDate()) != shown -> Check(now.plus(Duration.ofMillis(AWAY_MILLIS)).plusSeconds(5), wake = true)
            on(tomorrow) != shown -> Check(tomorrow.atStartOfDay(), wake = on(tomorrow) != LoopdIcon.EVERYDAY)
            else -> null
        }
    }

    /**
     * Sets the alarm for the next look. HiOS freezes Loopd and holds back
     * WorkManager and ordinary alarms, so a festival's is an alarm clock
     * (ADR 0008).
     */
    private fun plan(context: Context) {
        val check = nextCheck(LocalDateTime.now(), enabled(context)) ?: return
        val manager = context.getSystemService(AlarmManager::class.java)
        val at = check.at.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fire = PendingIntent.getBroadcast(context, 0, Intent(context, FestivalIconReceiver::class.java), flags)
        if (check.wake && manager.canScheduleExactAlarms()) {
            val open = PendingIntent.getActivity(context, 0, Intent(context, LoopdActivity::class.java), flags)
            try {
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, open), fire)
                return
            } catch (_: SecurityException) {
                // Taken away a moment ago: an ordinary alarm below.
            }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, fire)
    }

    private val inUse: Boolean
        get() = visible || leftAt?.let { SystemClock.elapsedRealtime() - it < AWAY_MILLIS } ?: false

    /** The icon that is on now. */
    fun current(context: Context): ComponentName = component(context, enabled(context))

    /** Shows today's icon, unless Loopd is being used, and plans the next look. */
    fun update(context: Context) {
        show(context)
        // On the screen, leaving it plans the next look.
        if (!visible) plan(context)
    }

    private fun show(context: Context) {
        val wanted = on(LocalDate.now())
        if (wanted == enabled(context) || inUse) return
        // All at once, so there is always exactly one.
        context.packageManager.setComponentEnabledSettings(
            LoopdIcon.entries.map { icon ->
                val state = when {
                    // As the manifest says: only the everyday one is on.
                    (icon == wanted) == (icon == LoopdIcon.EVERYDAY) -> PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
                    icon == wanted -> PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                    else -> PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                }
                ComponentEnabledSetting(component(context, icon), state, PackageManager.DONT_KILL_APP)
            },
        )
        CopyLinks.moveToIcon(context)
        BackgroundRuntime.get(context).log.add("icon_changed to=${wanted.name.lowercase()}")
    }

    private fun enabled(context: Context): LoopdIcon =
        LoopdIcon.entries.firstOrNull {
            it != LoopdIcon.EVERYDAY &&
                context.packageManager.getComponentEnabledSetting(component(context, it)) ==
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } ?: LoopdIcon.EVERYDAY

    // The store and tester builds have their own package, with these class names.
    private fun component(context: Context, icon: LoopdIcon) =
        ComponentName(context.packageName, "com.pursoth.loopd.${icon.alias}")
}

/** The alarm for the next look at the day. Only Loopd's own alarms reach it. */
class FestivalIconReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        FestivalIcons.update(context.applicationContext)
    }
}
