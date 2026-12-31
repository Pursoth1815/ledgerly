package com.pursoth.loopd.notices

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.service.notification.StatusBarNotification
import com.pursoth.loopd.LoopdActivity
import com.pursoth.loopd.R
import com.pursoth.loopd.bridge.NoticeAction
import com.pursoth.loopd.bridge.NoticeTone
import com.pursoth.loopd.bridge.PaymentNotice
import com.pursoth.loopd.bridge.ShownNotice

/**
 * Draws and removes the payment notifications (ADR 0008, screens N1 to N5),
 * in Android's own style. Dart decides what they say; nothing in them is
 * logged.
 *
 * - Each button that changes something needs the phone to be unlocked first.
 * - A lock screen that hides sensitive content shows only the title (the
 *   amount and the shop) and a smaller circle.
 */
class PaymentNotices(context: Context) {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    /** False when the owner, or the build, does not allow them. */
    private val allowed: Boolean
        get() = isDeclared(context) && enabled

    val enabled: Boolean get() = manager.areNotificationsEnabled()

    fun shown(): List<ShownNotice> = active().mapNotNull { notice ->
        val version = notice.notification.extras.getString(EXTRA_VERSION) ?: return@mapNotNull null
        ShownNotice(id = notice.tag.removePrefix(TAG), version = version)
    }

    fun show(notices: List<PaymentNotice>, onlyIfShown: Boolean) {
        if (!allowed) return
        createChannels()
        val before = active().associate { it.tag to toneOf(it.notification) }
        val posting = if (onlyIfShown) notices.filter { TAG + it.id in before } else notices
        if (posting.isEmpty()) return
        // Android may not list a new one at once, so count it here.
        updateSummary(before + posting.associate { TAG + it.id to it.tone })
        for (notice in posting) manager.notify(TAG + notice.id, NOTICE_ID, build(notice))
    }

    fun cancel(ids: List<String>) {
        val tags = ids.map { TAG + it }.toSet()
        val left = active().filter { it.tag !in tags }.associate { it.tag to toneOf(it.notification) }
        for (tag in tags) manager.cancel(tag, NOTICE_ID)
        updateSummary(left)
    }

    private fun active(): List<StatusBarNotification> =
        manager.activeNotifications.filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }

    private fun toneOf(notification: Notification): NoticeTone =
        NoticeTone.ofRaw(notification.extras.getInt(EXTRA_TONE, NoticeTone.REVIEW.raw)) ?: NoticeTone.REVIEW

    private fun build(notice: PaymentNotice): Notification {
        val channel = if (NoticeContent.isSpending(notice.tone)) CHANNEL_PAYMENTS else CHANNEL_OTHER
        val lockScreen = base(channel, notice)
            .setContentText(
                if (NoticeContent.isSpending(notice.tone)) "Unlock your phone to confirm" else "Unlock your phone to see it",
            )
            .setLargeIcon(Icon.createWithBitmap(NoticeIcons.large(context, notice.tone, small = true)))
            .build()
        val review = open(notice.id)
        val builder = base(channel, notice)
            .setContentText("${notice.status} · ${notice.text}")
            .setStyle(Notification.BigTextStyle().bigText("${notice.text}\n${notice.status}"))
            .setLargeIcon(Icon.createWithBitmap(NoticeIcons.large(context, notice.tone)))
            .setContentIntent(review)
            .setGroup(GROUP)
            .setGroupAlertBehavior(Notification.GROUP_ALERT_CHILDREN)
            // Changing what it says never makes a sound again.
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(lockScreen)
        NoticeContent.firstAction(notice.tone, notice.answer)?.let { builder.addAction(button(it, notice)) }
        builder.addAction(action("Review", review))
        NoticeContent.lastAction(notice.tone, notice.answer)?.let { builder.addAction(button(it, notice)) }
        builder.extras.putString(EXTRA_VERSION, notice.version)
        builder.extras.putInt(EXTRA_TONE, notice.tone.raw)
        return builder.build()
    }

    private fun base(channel: String, notice: PaymentNotice) = Notification.Builder(context, channel)
        .setSmallIcon(R.drawable.ic_notice)
        .setColor(NoticeIcons.accent(notice.tone))
        .setContentTitle(notice.title)
        .setWhen(notice.at)
        .setShowWhen(true)

    private fun action(label: String, intent: PendingIntent): Notification.Action =
        Notification.Action.Builder(null as Icon?, label, intent).setAuthenticationRequired(true).build()

    private fun button(action: NoticeAction, notice: PaymentNotice): Notification.Action {
        val name = NoticeContent.wireName(action)
        val intent = Intent(context, NoticeActionReceiver::class.java)
            // Its own action for each button and payment, or Android would
            // share one intent between them.
            .setAction("com.pursoth.loopd.notice.$name.${notice.id}")
            .putExtra(EXTRA_ACTION, name)
            .putExtra(EXTRA_ID, notice.id)
            .putExtra(EXTRA_VERSION, notice.version)
        return action(
            NoticeContent.label(action),
            PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT),
        )
    }

    /**
     * Opens Loopd for [target]. It always uses the Loopd that is already
     * there (CLEAR_TOP with SINGLE_TOP), because a second one would be a
     * second database writer (ADR 0013). No data URI: Flutter would read it
     * as a route.
     */
    private fun open(target: String): PendingIntent {
        val intent = Intent(context, LoopdActivity::class.java)
            .setAction("com.pursoth.loopd.notice.open.$target")
            .putExtra(EXTRA_OPEN, target)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    /**
     * The group over two or more (N4). It opens the Review Inbox, and has no
     * buttons or sound. See [NoticeContent.summaryChange] for why it stays
     * while one is left.
     */
    private fun updateSummary(tones: Map<String, NoticeTone>) {
        when (NoticeContent.summaryChange(tones.size)) {
            NoticeContent.SummaryChange.REMOVE -> return manager.cancel(SUMMARY_TAG, SUMMARY_ID)
            NoticeContent.SummaryChange.KEEP -> return
            NoticeContent.SummaryChange.SHOW -> Unit
        }
        val (title, text) = NoticeContent.summary(tones.values)
        val channel = if (tones.values.any(NoticeContent::isSpending)) CHANNEL_PAYMENTS else CHANNEL_OTHER
        manager.notify(
            SUMMARY_TAG,
            SUMMARY_ID,
            Notification.Builder(context, channel)
                .setSmallIcon(R.drawable.ic_notice)
                .setContentTitle(title)
                .setContentText(text)
                .setContentIntent(open(OPEN_INBOX))
                .setGroup(GROUP)
                .setGroupSummary(true)
                .setGroupAlertBehavior(Notification.GROUP_ALERT_CHILDREN)
                .setOnlyAlertOnce(true)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .build(),
        )
    }

    /** Two channels, so what is not spending can be made quieter in the phone's settings. */
    fun createChannels() = manager.createNotificationChannels(
        listOf(
            NotificationChannel(CHANNEL_PAYMENTS, "Payments to confirm", NotificationManager.IMPORTANCE_HIGH),
            NotificationChannel(CHANNEL_OTHER, "Not spending", NotificationManager.IMPORTANCE_DEFAULT),
        ),
    )

    companion object {
        const val EXTRA_ACTION = "loopd.action"
        const val EXTRA_ID = "loopd.id"
        const val EXTRA_VERSION = "loopd.version"
        const val EXTRA_OPEN = "loopd.open"
        const val OPEN_INBOX = "inbox"
        private const val EXTRA_TONE = "loopd.tone"

        private const val TAG = "payment:"
        private const val NOTICE_ID = 1
        private const val SUMMARY_TAG = "payments"
        private const val SUMMARY_ID = 2
        private const val GROUP = "loopd.payments"
        private const val CHANNEL_PAYMENTS = "payments"
        private const val CHANNEL_OTHER = "not_spending"

        /** Whether this build asks for notifications. Both do since the journey reminders (Phase 5). */
        fun isDeclared(context: Context): Boolean = runCatching {
            context.packageManager
                .getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong()))
                .requestedPermissions
                ?.contains(Manifest.permission.POST_NOTIFICATIONS) == true
        }.getOrDefault(false)
    }
}
