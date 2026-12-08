package com.pursoth.loopd.spikes

import android.Manifest
import android.app.AlertDialog
import android.app.NotificationManager
import android.content.Intent
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.widget.LinearLayout

/** SMS, payment notification and bank email buttons, in the personal build only (ADR 0017). */
object FlavorSpikes {
    fun addButtons(lab: SpikeLabActivity, column: LinearLayout) {
        lab.addButton(column, "11 · SMS: allow SMS permission") {
            lab.requestPermissions(arrayOf(Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_SMS), 11)
        }
        lab.addButton(column, "12 · SMS: read the inbox (counts only)") {
            lab.runSpike("SMS inbox") { report -> SmsSpike(lab.applicationContext).readInbox(report) }
        }
        lab.addButton(column, "13 · SMS: new messages received") {
            lab.runSpike("SMS received") { report -> SmsSpike(lab.applicationContext).showReceived(report) }
        }
        lab.addButton(column, "18 · Sample payment notifications in 5 s (made up; saves nothing)") {
            lab.runSpike("Sample notifications") { report -> NoticeSamples(lab.applicationContext).show(report) }
        }
        addMailButtons(lab, column)
    }

    /** Phase 6 spike: bank emails read from the mail app's notification (proposal Phase 6, step 1). */
    private fun addMailButtons(lab: SpikeLabActivity, column: LinearLayout) {
        val context = lab.applicationContext
        val component = MailNoticeSpikeService.component(context)
        lab.addButton(column, "19 · Bank emails: allow notification access") {
            lab.startActivity(
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                    .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, component.flattenToString()),
            )
        }
        lab.addButton(column, "20 · Bank emails: what arrived") {
            lab.runSpike("Bank emails") { report ->
                val granted = lab.getSystemService(NotificationManager::class.java)
                    .isNotificationListenerAccessGranted(component)
                report("Notification access: ${if (granted) "allowed" else "NOT allowed (tap button 19)"}")
                report("Reader connected now: ${if (MailNoticeSpikeService.connected != null) "yes" else "no"}")
                report("Other apps' notifications since Loopd started: ${MailNoticeSpikeService.otherApps} (counted, never read)")
                val log = MailNoticeSpikeService.logFile(context).let { if (it.exists()) it.readText().trim() else "" }
                report("Mail notifications, newest last:")
                if (log.isEmpty()) report("  (none yet)") else log.lines().takeLast(40).forEach { report("  $it") }
            }
        }
        lab.addButton(column, "21 · Bank emails: read the tray now") {
            lab.runSpike("Bank emails: tray") { report ->
                val reader = MailNoticeSpikeService.connected
                if (reader == null) {
                    NotificationListenerService.requestRebind(component)
                    report("The reader is not connected. Asked Android to connect it; tap 21 again in a few seconds.")
                } else {
                    report("Tray: ${MailNoticeSpikeService.readTray(reader)}")
                    report("Details are in button 20.")
                }
            }
        }
        lab.addButton(column, "22 · Bank emails: show texts, digits hidden (this screen only)") {
            val file = MailNoticeSpikeService.samplesFile(context)
            val text = if (file.exists()) file.readText().trim() else ""
            AlertDialog.Builder(lab)
                .setTitle("Payment-like mail notifications")
                .setMessage(text.ifEmpty { "None yet." } + "\n\nEvery digit is shown as #. Not saved to the results and not shared.")
                .setPositiveButton("Close", null)
                .show()
        }
        // ADR 0018: the real app must let go of the reader when it leaves the
        // screen, so HiOS finds Loopd closed and SMS still arrive (ADR 0007),
        // and connect it again when it opens. This tests the reconnect.
        lab.addButton(column, "24 · Bank emails: disconnect the reader (as Loopd will when it leaves the screen)") {
            lab.runSpike("Bank emails: disconnect") { report ->
                val reader = MailNoticeSpikeService.connected
                if (reader == null) {
                    report("The reader was not connected.")
                } else {
                    reader.requestUnbind()
                    report("Asked Android to disconnect the reader. Tap 21 to connect it again.")
                }
            }
        }
        lab.addButton(column, "23 · Bank emails: clear their log and texts") {
            lab.runSpike("Bank emails: clear") { report ->
                MailNoticeSpikeService.clear(context)
                report("Cleared the bank email log, texts and seen list.")
            }
        }
    }
}
