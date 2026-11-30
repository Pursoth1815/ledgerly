package com.pursoth.loopd.spikes

import android.app.NotificationManager
import android.content.Context
import com.pursoth.loopd.bridge.NoticeTone
import com.pursoth.loopd.bridge.PaymentNotice
import com.pursoth.loopd.notices.PaymentNotices

/**
 * One of each payment notification, to see how HiOS draws them. Everything
 * is made up. None of them is in the inbox, so their buttons find nothing
 * and change nothing, and they go away once Loopd checks the inbox.
 */
class NoticeSamples(private val context: Context) {
    fun show(report: (String) -> Unit) {
        val allowed = context.getSystemService(NotificationManager::class.java).areNotificationsEnabled()
        report("Notifications allowed: $allowed")
        if (!allowed) return
        report("Showing in 5 s. Lock the phone now to see the lock screen.")
        Thread.sleep(DELAY_MILLIS)
        val now = System.currentTimeMillis()
        fun sample(id: String, tone: NoticeTone, title: String, text: String, status: String) =
            PaymentNotice("sample-$id", "0", tone, title, text, status, now)
        PaymentNotices(context).show(
            listOf(
                sample("bill", NoticeTone.CARD_BILL, "₹8,450 · Card bill paid", "Primary → Kiwi", "Not spending"),
                sample("transfer", NoticeTone.TRANSFER, "₹5,000 · Self transfer", "Savings → Primary", "Not spending"),
                sample("cash", NoticeTone.CASH, "₹2,000 · ATM cash", "Primary ••2210", "Not spending"),
                sample("in", NoticeTone.MONEY_IN, "₹45,000 · Money received", "Salary ••5530", "Not spending"),
                sample("new", NoticeTone.REVIEW, "₹240 · Chai Kings", "Kiwi ••4417 · Credit Card", "New shop · pick a category"),
                sample("ready", NoticeTone.READY, "₹180 · Chai Kings", "Kiwi ••4417 · Credit Card", "Snacks"),
            ),
            onlyIfShown = false,
        )
        report("Shown: 6 samples")
    }

    private companion object {
        const val DELAY_MILLIS = 5_000L
    }
}
