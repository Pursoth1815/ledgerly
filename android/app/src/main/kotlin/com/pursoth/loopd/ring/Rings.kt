package com.pursoth.loopd.ring

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.media.AudioAttributes
import android.os.Bundle
import android.provider.Settings
import android.view.View
import android.widget.RemoteViews
import com.pursoth.loopd.R
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.background.logPosted
import com.pursoth.loopd.bills.Bills
import com.pursoth.loopd.documents.Documents
import com.pursoth.loopd.journeys.Journeys
import com.pursoth.loopd.tasks.TaskReceiver
import com.pursoth.loopd.tasks.Tasks
import java.time.Instant
import java.time.ZoneId

/**
 * Reminders that ring like an alarm (owner, 2 Jan 2027, mockup 43, ADR 0008).
 *
 * Android plays the alarm, not Loopd: a notification that sounds again and
 * again until it is stopped, at the alarm volume, so it rings on silent and
 * while HiOS freezes Loopd. Android takes it away after a minute. The
 * reminder's own notification is drawn quietly under it, so that is what
 * stays when nobody stops it.
 *
 * On a locked phone it opens [RingActivity]; on one in use it is a strip at
 * the top.
 */
object Rings {
    private const val CHANNEL = "alarms"
    private const val NOTICE_ID = 8
    private const val TAG = "ring:"
    private const val EXTRA = "loopd.ring"

    /** Told when one begins or ends, while the alarm screen is open. */
    @Volatile
    var onChange: (() -> Unit)? = null

    fun start(context: Context, item: RingItem) {
        val app = context.applicationContext
        val manager = app.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "Alarms", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Tasks, payments, card bills, documents and tickets to book, ringing for a minute"
                setSound(
                    // The phone's own alarm sound, whichever it is then.
                    Settings.System.DEFAULT_ALARM_ALERT_URI,
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build(),
                )
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 600, 400)
            },
        )
        val screen = PendingIntent.getActivity(
            app,
            0,
            screen(app, item),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = Notification.Builder(app, CHANNEL)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(item.kind.colour)
            .setContentTitle(item.seen)
            .setContentText(RingItem.clock(minuteOf(item.at)))
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomBigContentView(strip(app, item))
            .setCustomHeadsUpContentView(strip(app, item))
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(
                Notification.Builder(app, CHANNEL).setSmallIcon(R.drawable.ic_notice).setColor(item.kind.colour)
                    .setContentTitle(item.title).build(),
            )
            .setCategory(Notification.CATEGORY_ALARM)
            .setFullScreenIntent(screen, true)
            .setContentIntent(screen)
            .setTimeoutAfter(RingItem.RING_MILLIS)
            .addExtras(Bundle().apply { putString(EXTRA, item.toJson()) })
            .build()
        notification.flags = notification.flags or Notification.FLAG_INSISTENT
        manager.notify(tag(item), NOTICE_ID, notification)
        app.logPosted("ring")
        onChange?.invoke()
    }

    /** What rings now, the newest first. */
    fun active(context: Context): List<RingItem> =
        context.getSystemService(NotificationManager::class.java).activeNotifications
            .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
            .mapNotNull { RingItem.fromJson(it.notification.extras.getString(EXTRA)) }
            .filter { it.endsAt > System.currentTimeMillis() }
            .sortedByDescending { it.at }

    /** On the notification that stays under it. */
    fun rang(at: Long) = "Rang at ${RingItem.clock(minuteOf(at))}"

    fun itemOf(intent: Intent?): RingItem? = RingItem.fromJson(intent?.getStringExtra(EXTRA))

    /** Quiet now; its own notification stays. */
    fun silence(context: Context, item: RingItem) {
        context.getSystemService(NotificationManager::class.java).cancel(tag(item), NOTICE_ID)
        // Android rings one at a time: with two at once, the other rings again.
        active(context).firstOrNull { it.kind != item.kind || it.key != item.key }
            ?.let { start(context, it.copy(at = System.currentTimeMillis())) }
        onChange?.invoke()
    }

    fun stop(context: Context, item: RingItem) {
        silence(context, item)
        when (item.kind) {
            RingKind.TASK, RingKind.PAYMENT -> Tasks.keeper(context).done(item.key)
            RingKind.TRIP -> Journeys.bookKeeper(context).stop(item.key)
            RingKind.BILL -> Bills.keeper(context).stop(item.key)
            RingKind.DOCUMENT -> Documents.keeper(context).stop(item.key)
        }
    }

    fun snooze(context: Context, item: RingItem) {
        silence(context, item)
        val now = System.currentTimeMillis()
        val until = item.snoozeAt?.takeIf { it > now } ?: (now + item.snoozeMinutes * 60_000L)
        when (item.kind) {
            RingKind.TASK, RingKind.PAYMENT -> Tasks.keeper(context).snooze(item.key)
            RingKind.TRIP -> Journeys.bookKeeper(context).snooze(item.key, until)
            RingKind.BILL -> Bills.keeper(context).snooze(item.key, until)
            RingKind.DOCUMENT -> Documents.keeper(context).snooze(item.key, until)
        }
    }

    /**
     * Done ticks the task; Paid opens the expense form, and the reminder
     * stays until that is saved. Both change Loopd's data, so the phone must
     * be unlocked first (ADR 0008).
     */
    fun act(context: Context, item: RingItem) {
        silence(context, item)
        when (item.kind) {
            RingKind.TASK -> Tasks.broadcast(context, TaskReceiver.ACTION_DONE, item.key)!!.send()
            RingKind.PAYMENT -> context.startActivity(Journeys.openIntent(context, pay(item)))
            else -> Unit
        }
    }

    private fun pay(item: RingItem) = "pay:" + item.key.substringAfter(':')

    private fun tag(item: RingItem) = "$TAG${item.kind.name}:${item.key}"

    private fun screen(context: Context, item: RingItem) = Intent(context, RingActivity::class.java)
        .setAction("com.pursoth.loopd.ring.open.${tag(item)}")
        .putExtra(EXTRA, item.toJson())
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

    fun minuteOf(at: Long): Int =
        Instant.ofEpochMilli(at).atZone(ZoneId.systemDefault()).let { it.hour * 60 + it.minute }

    /** The strip (43f): what it is, and its buttons, in the line that runs out. */
    private fun strip(context: Context, item: RingItem) = RemoteViews(context.packageName, R.layout.ring_strip).apply {
        setTextViewText(R.id.ring_title, item.seen)
        setTextViewText(R.id.ring_time, RingItem.clock(minuteOf(item.at)))
        val colour = ColorStateList.valueOf(item.kind.colour)
        setColorStateList(R.id.ring_edge, "setIndeterminateTintList", colour)
        setColorStateList(R.id.ring_mark, "setBackgroundTintList", colour)
        setColorStateList(R.id.ring_act, "setBackgroundTintList", colour)
        setOnClickPendingIntent(R.id.ring_snooze, button(context, RingReceiver.ACTION_SNOOZE, item))
        setOnClickPendingIntent(R.id.ring_stop, button(context, RingReceiver.ACTION_STOP, item))
        if (item.act == null) {
            setViewVisibility(R.id.ring_act, View.GONE)
        } else {
            setTextViewText(R.id.ring_act, item.act)
            // Paid opens Loopd, which only an activity's own intent may do
            // from a notification (Android 12's trampoline rule).
            setOnClickPendingIntent(
                R.id.ring_act,
                if (item.kind == RingKind.PAYMENT) {
                    Journeys.open(context, pay(item))
                } else {
                    button(context, RingReceiver.ACTION_ACT, item)
                },
            )
        }
    }

    private fun button(context: Context, action: String, item: RingItem): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        // Its own action for each, or Android would share one intent.
        Intent(context, RingReceiver::class.java).setAction("$action.${tag(item)}").putExtra(EXTRA, item.toJson()),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /** Paid on the strip opened Loopd: nothing rings on over its form. */
    fun paidOpened(context: Context, target: String?) {
        val task = target?.removePrefix("pay:")?.takeIf { it != target } ?: return
        active(context).filter { it.kind == RingKind.PAYMENT && it.key.endsWith(":$task") }.forEach { silence(context, it) }
    }

    fun locked(context: Context): Boolean = context.getSystemService(KeyguardManager::class.java).isDeviceLocked
}

/** Snooze, Stop or Done on the strip. Not exported: only Loopd's own buttons reach it. */
class RingReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IdleExit.poke(context)
        val item = Rings.itemOf(intent) ?: return
        val action = intent.action ?: return
        when {
            action.startsWith(ACTION_SNOOZE) -> Rings.snooze(context, item)
            action.startsWith(ACTION_STOP) -> Rings.stop(context, item)
            // On a locked phone it only goes quiet: its notification has a
            // Done that asks to unlock.
            action.startsWith(ACTION_ACT) -> if (Rings.locked(context)) Rings.silence(context, item) else Rings.act(context, item)
        }
    }

    companion object {
        const val ACTION_SNOOZE = "com.pursoth.loopd.ring.snooze"
        const val ACTION_STOP = "com.pursoth.loopd.ring.stop"
        const val ACTION_ACT = "com.pursoth.loopd.ring.act"
    }
}
