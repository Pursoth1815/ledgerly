package com.pursoth.loopd.journeys

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.pursoth.loopd.background.BackgroundRunLog
import com.pursoth.loopd.background.BackgroundRuntime
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.bills.Bills
import com.pursoth.loopd.documents.Documents
import com.pursoth.loopd.icon.FestivalIcons
import com.pursoth.loopd.tasks.Tasks

/**
 * A journey or Book by alarm, Done, or a notification swiped away. Not exported: only
 * Loopd's own alarms and buttons reach it. None of it needs Dart.
 */
class JourneyReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val tripId = intent.getStringExtra(Journeys.EXTRA_TRIP) ?: return
        val action = intent.action ?: return
        // Each action ends with "." and the trip, so one never starts another.
        when {
            action.startsWith("$ACTION_ALARM.") -> Journeys.keeper(context).refresh()
            action.startsWith("$ACTION_DONE.") -> Journeys.keeper(context).done(tripId)
            action.startsWith("$ACTION_SWIPED.") -> Journeys.keeper(context).swiped(tripId)
            action.startsWith("$ACTION_BOOK_ALARM.") -> Journeys.bookKeeper(context).refresh()
            action.startsWith("$ACTION_BOOK_SWIPED.") -> Journeys.bookKeeper(context).swiped(tripId)
        }
    }

    companion object {
        const val ACTION_ALARM = "com.pursoth.loopd.journey.alarm"
        const val ACTION_DONE = "com.pursoth.loopd.journey.done"
        const val ACTION_SWIPED = "com.pursoth.loopd.journey.swiped"
        const val ACTION_BOOK_ALARM = "com.pursoth.loopd.bookby.alarm"
        const val ACTION_BOOK_SWIPED = "com.pursoth.loopd.bookby.swiped"
    }
}

/**
 * What the phone itself announces: a restart, an update of Loopd, a new time
 * or time zone, or the exact-alarm switch. Alarms are set again, the card
 * bills', tasks' and documents' too, and, after a restart, the ticket is put back. HiOS may hold
 * these back; opening Loopd does the same.
 */
class JourneySystemReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action !in ACTIONS) return
        BackgroundRuntime.get(context).log.add("alarms_set_again after=${intent.action?.substringAfterLast('.')}", BackgroundRunLog.REMIND)
        IdleExit.poke(context)
        Journeys.keeper(context).refresh()
        Journeys.bookKeeper(context).refresh()
        Bills.keeper(context).refresh()
        Tasks.keeper(context).refresh()
        Documents.keeper(context).refresh()
        FestivalIcons.update(context)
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
