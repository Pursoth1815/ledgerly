package com.pursoth.loopd.usage

/** One of Android's usage events, reduced to what [UsageTally] needs. */
data class UsageEventLite(
    val time: Long,
    val kind: Kind,
    val packageName: String = "",
    val className: String = "",
) {
    enum class Kind { RESUMED, PAUSED, STOPPED, SCREEN_OFF, SHUTDOWN, UNLOCKED }
}

/** One day's figures: [dayStart] up to [dayEnd], in milliseconds since 1970. */
class DayTally(val dayStart: Long, val dayEnd: Long) {
    /** Time on screen in each of the day's 24 hours. */
    val hours = LongArray(24)
    var unlocks = 0
    val millis = mutableMapOf<String, Long>()
    val opens = mutableMapOf<String, Int>()
}

/**
 * Works out screen time per day, per hour and per app from usage events, the
 * way the Phase 0B test matched Android's own Digital Wellbeing (ADR 0020).
 *
 * An app is on screen from one of its activities resuming until that
 * activity pauses or stops, the screen goes off or the phone shuts down.
 * Only [counted] apps count, which leaves out the home screen and system
 * screens that are not in the app drawer. An open is a counted app coming to
 * the front after another counted app, the [home] screen or a screen-off,
 * so moving between one app's own screens is not an open. Events before the
 * first day only start sessions: their time before midnight is not counted.
 *
 * [dayStarts] are local midnights, oldest first; the last day ends at [end],
 * which is now. At [end], only the activity resumed last is still on screen.
 */
class UsageTally(
    dayStarts: List<Long>,
    private val end: Long,
    private val counted: (String) -> Boolean,
    private val home: (String) -> Boolean,
) {
    private val days = dayStarts.mapIndexed { i, start ->
        DayTally(start, if (i + 1 < dayStarts.size) dayStarts[i + 1] else end)
    }
    private val rangeStart = dayStarts.first()

    /** Activities on screen now ("package/class"), and since when. */
    private val open = mutableMapOf<String, Long>()
    private var lastResumed: String? = null

    /** The app at the front, for counting opens; null after a screen-off. */
    private var front: String? = null

    fun add(event: UsageEventLite) {
        val key = event.packageName + "/" + event.className
        when (event.kind) {
            UsageEventLite.Kind.RESUMED -> {
                val app = event.packageName
                if (counted(app)) {
                    if (app != front && event.time >= rangeStart) dayAt(event.time)?.opens?.merge(app, 1, Int::plus)
                    open[key] = event.time
                    lastResumed = key
                    front = app
                } else if (home(app)) {
                    front = app
                }
            }
            UsageEventLite.Kind.PAUSED, UsageEventLite.Kind.STOPPED -> {
                val from = open.remove(key) ?: return
                credit(event.packageName, from, event.time)
            }
            UsageEventLite.Kind.SCREEN_OFF, UsageEventLite.Kind.SHUTDOWN -> {
                open.forEach { (k, from) -> credit(k.substringBefore('/'), from, event.time) }
                open.clear()
                front = null
            }
            UsageEventLite.Kind.UNLOCKED -> if (event.time >= rangeStart) dayAt(event.time)?.let { it.unlocks++ }
        }
    }

    /** The days, once every event is in. */
    fun finish(): List<DayTally> {
        // A lost pause would otherwise run on to now.
        lastResumed?.let { key -> open[key]?.let { from -> credit(key.substringBefore('/'), from, end) } }
        open.clear()
        return days
    }

    private fun dayAt(time: Long): DayTally? = days.firstOrNull { time >= it.dayStart && time < it.dayEnd }

    private fun credit(app: String, start: Long, stop: Long) {
        val from = maxOf(start, rangeStart)
        val to = minOf(stop, end)
        if (to <= from) return
        for (day in days) {
            val a = maxOf(from, day.dayStart)
            val b = minOf(to, day.dayEnd)
            if (b <= a) continue
            day.millis.merge(app, b - a, Long::plus)
            var t = a
            while (t < b) {
                val hour = ((t - day.dayStart) / HOUR).toInt().coerceIn(0, 23)
                val hourEnd = if (hour == 23) b else minOf(b, day.dayStart + (hour + 1) * HOUR)
                day.hours[hour] += hourEnd - t
                t = hourEnd
            }
        }
    }

    private companion object {
        const val HOUR = 3_600_000L
    }
}
