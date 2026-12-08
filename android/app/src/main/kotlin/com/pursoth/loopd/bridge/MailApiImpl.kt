package com.pursoth.loopd.bridge

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.pursoth.loopd.mail.MailFlavor
import com.pursoth.loopd.mail.MailReader

/**
 * Bank emails from Gmail (Phase 6, ADR 0019). Every call but
 * [openAppPasswords] runs on Pigeon's background thread, so the network is
 * never used on the main thread. In the store build there is no reader and
 * every answer is `unavailable`.
 */
class MailApiImpl(private val context: Context, private val reader: MailReader?) : MailApi {
    override fun connect(address: String, appPassword: String): MailConnectResult =
        reader?.connect(address, appPassword) ?: MailConnectResult(MailProblem.UNAVAILABLE)

    override fun fetch(address: String, uidValidity: Long, lastUid: Long): MailFetchResult =
        reader?.fetch(address, uidValidity, lastUid)
            ?: MailFetchResult(MailProblem.UNAVAILABLE, uidValidity, lastUid, emptyList())

    override fun hasPassword(address: String): Boolean = reader?.hasPassword(address) ?: false

    override fun forget(address: String) {
        reader?.forget(address)
    }

    override fun openAppPasswords() {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(APP_PASSWORDS))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            // No browser: the steps on screen still say where to go.
        }
    }

    companion object {
        /** Google's own page; Loopd only hands it to the browser. */
        const val APP_PASSWORDS = "https://myaccount.google.com/apppasswords"

        @Volatile
        private var instance: MailApiImpl? = null

        fun shared(context: Context): MailApiImpl = instance ?: synchronized(this) {
            instance ?: MailApiImpl(context.applicationContext, MailFlavor.reader(context.applicationContext))
                .also { instance = it }
        }
    }
}
