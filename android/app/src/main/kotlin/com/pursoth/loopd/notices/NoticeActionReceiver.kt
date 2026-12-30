package com.pursoth.loopd.notices

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.pursoth.loopd.background.BackgroundJobWorker
import com.pursoth.loopd.background.BackgroundRunLog
import com.pursoth.loopd.background.BackgroundRuntime
import com.pursoth.loopd.background.IdleExit

/**
 * A button on a payment notification. It takes the notification away and
 * starts the Dart job that does the work (ADR 0013); the job shows it again
 * if nothing was changed. Not exported: only Loopd's own buttons reach it.
 */
class NoticeActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val action = intent.getStringExtra(PaymentNotices.EXTRA_ACTION)
        val id = intent.getStringExtra(PaymentNotices.EXTRA_ID)
        val payload = NoticeContent.payload(action, id, intent.getStringExtra(PaymentNotices.EXTRA_VERSION)) ?: return
        BackgroundRuntime.get(context).log.add("notice_action action=$action start_job=$JOB", BackgroundRunLog.SMS)
        // Queued first, so the tap is never lost. A second one on the same
        // payment runs after the first, and checks the inbox again.
        BackgroundJobWorker.enqueue(
            context,
            JOB,
            uniqueName = "notice_$id",
            expedited = true,
            payload = payload,
            afterExisting = true,
        )
        PaymentNotices(context).cancel(listOf(id!!))
    }

    companion object {
        /** The Dart job (`NoticeActionJob`). */
        const val JOB = "notice.act"
    }
}
