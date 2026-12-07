package com.pursoth.loopd.journeys

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.pursoth.loopd.background.IdleExit

/**
 * A journey alarm, Done, or a notification swiped away. Not exported: only
 * Loopd's own alarms and buttons reach it. None of it needs Dart.
 */
class JourneyReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val tripId = intent.getStringExtra(Journeys.EXTRA_TRIP) ?: return
        val keeper = Journeys.keeper(context)
        val action = intent.action ?: return
        when {
            action.startsWith(ACTION_ALARM) -> keeper.refresh()
            action.startsWith(ACTION_DONE) -> keeper.done(tripId)
            action.startsWith(ACTION_SWIPED) -> keeper.swiped(tripId)
        }
    }

    companion object {
        const val ACTION_ALARM = "com.pursoth.loopd.journey.alarm"
        const val ACTION_DONE = "com.pursoth.loopd.journey.done"
        const val ACTION_SWIPED = "com.pursoth.loopd.journey.swiped"
    }
}

/**
 * What the phone itself announces: a restart, an update of Loopd, a new time
 * or time zone, or the exact-alarm switch. Alarms are set again and, after a
 * restart, the ticket is put back. HiOS may hold these back; opening Loopd
 * does the same.
 */
class JourneySystemReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action !in ACTIONS) return
        IdleExit.poke(context)
        Journeys.keeper(context).refresh()
    }

    companion object {
        private val ACTIONS = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED,
        )
    }
}
