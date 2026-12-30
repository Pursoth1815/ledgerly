package com.pursoth.loopd.sms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import com.pursoth.loopd.background.BackgroundJobWorker
import com.pursoth.loopd.background.BackgroundRunLog
import com.pursoth.loopd.background.BackgroundRuntime
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.bridge.SmsApiImpl

/**
 * Starts the SMS scan when a message arrives from a business sender (ADR
 * 0007, ADR 0013). The scan reads the inbox from where it last stopped, so
 * this only makes it sooner; nothing is read or kept here.
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Any SMS may have started Loopd; it must not stay to be frozen.
        IdleExit.poke(context)
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val first = Telephony.Sms.Intents.getMessagesFromIntent(intent)?.firstOrNull() ?: return
        if (!SmsApiImpl.isBusiness(first.originatingAddress)) return
        BackgroundRuntime.get(context).log.add("sms_received start_job=$JOB", BackgroundRunLog.SMS)
        BackgroundJobWorker.enqueue(context, JOB, uniqueName = "sms_scan", expedited = true)
    }

    companion object {
        /** The Dart job that reads new messages (`SmsScanJob`). */
        const val JOB = "sms.scan"
    }
}
