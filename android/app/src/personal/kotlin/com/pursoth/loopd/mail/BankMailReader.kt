package com.pursoth.loopd.mail

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

/**
 * The reader Android connects when notification access is on for Loopd
 * (Phase 6, ADR 0018). Personal build only; the store build never has it
 * (ADR 0017).
 *
 * It must not keep Loopd running: a connected reader keeps the process
 * alive, HiOS then freezes it instead of closing it, and a frozen Loopd
 * never receives an SMS (ADR 0007). So it lets go of itself when Android
 * connects it with no Loopd screen open, and [MailReader] lets go of it when
 * Loopd leaves the screen. Loopd connects it again when it opens.
 *
 * It reads nothing on its own. A mail notification that arrives while Loopd
 * is on screen only tells Loopd to read the tray; any other app's
 * notification is ignored at once.
 */
class BankMailReader : NotificationListenerService() {
    override fun onListenerConnected() {
        if (!MailReader.onScreen) {
            Log.i(TAG, "connected_off_screen let_go")
            requestUnbind()
            return
        }
        MailReader.connected = this
        Log.i(TAG, "connected")
        MailReader.changed()
    }

    override fun onListenerDisconnected() {
        if (MailReader.connected === this) MailReader.connected = null
        Log.i(TAG, "disconnected")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (!MailFilter.isMail(sbn.packageName, sbn.notification.category)) return
        if (MailReader.onScreen) MailReader.changed()
    }

    companion object {
        private const val TAG = "loopd.mail"
    }
}
