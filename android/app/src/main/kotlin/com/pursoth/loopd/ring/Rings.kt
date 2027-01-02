package com.pursoth.loopd.ring

import android.app.AlarmManager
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
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.View
import android.widget.RemoteViews
import com.pursoth.loopd.R
import com.pursoth.loopd.background.IdleExit
import com.pursoth.loopd.background.logPosted
import com.pursoth.loopd.bills.Bills
import com.pursoth.loopd.documents.Documents
import com.pursoth.loopd.journeys.Journeys
import com.pursoth.loopd.journeys.pictureOf
import com.pursoth.loopd.tasks.TaskReceiver
import com.pursoth.loopd.tasks.Tasks
import java.time.Instant
import java.time.ZoneId

/**
 * Reminders that ring like an alarm (owner, 2 Jan 2027, mockup 43, ADR 0008).
 *
 * Android plays the alarm, not Loopd: a notification that sounds again and
 * again until it is stopped, at the alarm volume, so it rings on silent and
 * while HiOS freezes Loopd. Android takes it away after a minute. It is the
 * only one while it rings; the reminder's own notification is drawn when the
 * minute is over and nobody stopped it.
 *
 * It opens [RingActivity], on a phone in use too when Loopd may show over
 * other apps. Without that it is a strip at the top there.
 */
object Rings {
    private const val CHANNEL = "alarms"

    /** While the alarm screen is open: that plays the sound ([RingSound]), and no strip covers it. */
    private const val CHANNEL_SCREEN = "alarms_open"
    private const val NOTICE_ID = 8
    private const val TAG = "ring:"
    private const val EXTRA = "loopd.ring"

    /** Before the tag of one that rang, until its own notification is drawn. */
    private const val OVER = "over:"

    /** How long Android has to open the alarm screen before the strip comes instead. */
    private const val SCREEN_MILLIS = 900L

    /** Told when one begins or ends, while the alarm screen is open; null when it is not. */
    @Volatile
    var onChange: (() -> Unit)? = null

    /** The alarm screen is open and sounds from here on. */
    fun screenOpened(context: Context) {
        active(context).ifEmpty { return }.forEach { post(context.applicationContext, it, CHANNEL_SCREEN) }
        RingSound.onEnd = null
        RingSound.start(context)
    }

    /**
     * The alarm screen was left while it still rings: the strip comes, with
     * its sound. Not when the phone's screen went off: the strip would turn
     * it on again.
     */
    fun screenLeft(context: Context) {
        val ringing = active(context)
        if (ringing.isNotEmpty() && !context.getSystemService(PowerManager::class.java).isInteractive) {
            RingSound.onEnd = {
                IdleExit.ringing = false
                IdleExit.poke(context.applicationContext)
            }
            return
        }
        RingSound.stop(context)
        ringing.firstOrNull()?.let { post(context.applicationContext, it, CHANNEL) }
    }

    /** A reminder's own notification, or its alarm when it is [alert]. */
    fun draw(context: Context, kind: RingKind, key: String, alert: Boolean, ring: (Long) -> RingItem, quiet: (String?) -> Unit) {
        val kept = kept(context)
        when {
            alert -> start(context, ring(System.currentTimeMillis()))
            // New words while it rings wait until it is over.
            kept.contains(tag(kind, key)) -> Unit
            else -> quiet(RingItem.fromJson(kept.getString(OVER + tag(kind, key), null))?.let { rang(it.at) })
        }
    }

    private fun start(context: Context, item: RingItem) {
        val app = context.applicationContext
        kept(app).edit().putString(tag(item), item.toJson()).commit()
        setOverAlarm(app, item)
        // Android opens the screen itself only on a locked phone.
        val open = Settings.canDrawOverlays(app) && !locked(app) && app.getSystemService(PowerManager::class.java).isInteractive
        post(app, item, if (open || onChange != null) CHANNEL_SCREEN else CHANNEL)
        if (open && onChange == null) {
            app.startActivity(screen(app, item))
            // Android and HiOS say nothing when they refuse it.
            Handler(Looper.getMainLooper()).postDelayed(
                { if (onChange == null && kept(app).contains(tag(item))) post(app, item, CHANNEL) },
                SCREEN_MILLIS,
            )
        }
        app.logPosted("ring")
        onChange?.invoke()
    }

    private fun post(app: Context, item: RingItem, channel: String) {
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
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_SCREEN, "Alarms, screen open", NotificationManager.IMPORTANCE_LOW).apply {
                description = "The same alarms while their screen shows: the screen makes the sound"
            },
        )
        val screen = PendingIntent.getActivity(
            app,
            0,
            screen(app, item),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = Notification.Builder(app, channel)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(item.kind.colour)
            .setContentTitle(item.seen)
            .setContentText(RingItem.clock(minuteOf(item.at)))
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomBigContentView(strip(app, item))
            .setCustomHeadsUpContentView(strip(app, item))
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(
                Notification.Builder(app, channel).setSmallIcon(R.drawable.ic_notice).setColor(item.kind.colour)
                    .setContentTitle(item.title).build(),
            )
            .setCategory(Notification.CATEGORY_ALARM)
            .setFullScreenIntent(screen, true)
            .setContentIntent(screen)
            // Swiped away, or its minute is over.
            .setDeleteIntent(button(app, RingReceiver.ACTION_OVER, item))
            .setTimeoutAfter((item.endsAt - System.currentTimeMillis()).coerceAtLeast(1))
            .addExtras(Bundle().apply { putString(EXTRA, item.toJson()) })
            .build()
        notification.flags = notification.flags or Notification.FLAG_INSISTENT
        manager.notify(tag(item), NOTICE_ID, notification)
    }

    /** What rings now, the newest first. */
    fun active(context: Context): List<RingItem> =
        context.getSystemService(NotificationManager::class.java).activeNotifications
            .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
            .mapNotNull { RingItem.fromJson(it.notification.extras.getString(EXTRA)) }
            // Android takes a stopped one away a moment later.
            .filter { it.endsAt > System.currentTimeMillis() && kept(context).contains(tag(it)) }
            .sortedByDescending { it.at }

    /** The keys of [kind] that ring, or rang and have no notification of their own yet. */
    fun held(context: Context, kind: RingKind): Set<String> {
        val start = tag(kind, "")
        return kept(context).all.keys.map { it.removePrefix(OVER) }.filter { it.startsWith(start) }.map { it.removePrefix(start) }.toSet()
    }

    /** Those whose minute is over leave their own notification, also after a restart. */
    fun over(context: Context) {
        val now = System.currentTimeMillis()
        kept(context).all.filterKeys { !it.startsWith(OVER) }.values
            .mapNotNull { RingItem.fromJson(it as? String) }.filter { it.endsAt <= now }.forEach { leave(context, it) }
    }

    /** Nobody stopped it: its own notification takes its place. */
    private fun leave(context: Context, item: RingItem) {
        val kept = kept(context)
        if (!kept.contains(tag(item))) return
        kept.edit().putString(OVER + tag(item), item.toJson()).commit()
        end(context, item.kind, item.key)
        when (item.kind) {
            RingKind.TASK, RingKind.PAYMENT -> Tasks.keeper(context).redraw(item.key)
            RingKind.TRIP -> Journeys.bookKeeper(context).redraw(item.key)
            RingKind.BILL -> Bills.keeper(context).redraw(item.key)
            RingKind.DOCUMENT -> Documents.keeper(context).redraw(item.key)
        }
        kept.edit().remove(OVER + tag(item)).commit()
    }

    /** It rings no more. */
    fun end(context: Context, kind: RingKind, key: String) {
        val kept = kept(context)
        val tag = tag(kind, key)
        val item = RingItem.fromJson(kept.getString(tag, null)) ?: return
        kept.edit().remove(tag).commit()
        context.getSystemService(AlarmManager::class.java).cancel(button(context, RingReceiver.ACTION_OVER, item))
        context.getSystemService(NotificationManager::class.java).cancel(tag, NOTICE_ID)
        if (kept.all.keys.all { it.startsWith(OVER) }) RingSound.stop(context)
        onChange?.invoke()
    }

    /** An alarm clock, the only kind HiOS lets through (ADR 0008): Android tells nobody that the minute is over. */
    private fun setOverAlarm(context: Context, item: RingItem) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val fire = button(context, RingReceiver.ACTION_OVER, item)
        try {
            manager.setAlarmClock(AlarmManager.AlarmClockInfo(item.endsAt, null), fire)
        } catch (_: SecurityException) {
            // Exact alarms are off.
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, item.endsAt, fire)
        }
    }

    private fun rang(at: Long) = "Rang at ${RingItem.clock(minuteOf(at))}"

    fun itemOf(intent: Intent?): RingItem? = RingItem.fromJson(intent?.getStringExtra(EXTRA))

    /** Quiet now; its own notification takes its place. */
    fun silence(context: Context, item: RingItem) {
        leave(context, item)
        ringNext(context, item)
    }

    private fun answered(context: Context, item: RingItem) {
        end(context, item.kind, item.key)
        ringNext(context, item)
    }

    /** Android rings one at a time: with two at once, the other rings again. */
    private fun ringNext(context: Context, item: RingItem) {
        active(context).firstOrNull { tag(it) != tag(item) }?.let { start(context, it.copy(at = System.currentTimeMillis())) }
    }

    fun stop(context: Context, item: RingItem) {
        answered(context, item)
        when (item.kind) {
            RingKind.TASK, RingKind.PAYMENT -> Tasks.keeper(context).done(item.key)
            RingKind.TRIP -> Journeys.bookKeeper(context).stop(item.key)
            RingKind.BILL -> Bills.keeper(context).stop(item.key)
            RingKind.DOCUMENT -> Documents.keeper(context).stop(item.key)
        }
    }

    fun snooze(context: Context, item: RingItem) {
        answered(context, item)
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
        if (item.kind == RingKind.TASK) answered(context, item) else silence(context, item)
        when (item.kind) {
            RingKind.TASK -> Tasks.broadcast(context, TaskReceiver.ACTION_DONE, item.key)!!.send()
            RingKind.PAYMENT -> context.startActivity(Journeys.openIntent(context, pay(item)))
            else -> Unit
        }
    }

    private fun pay(item: RingItem) = "pay:" + item.key.substringAfter(':')

    private fun tag(item: RingItem) = tag(item.kind, item.key)

    /** A payment is a task, and may become one while it rings. */
    private fun tag(kind: RingKind, key: String) = "$TAG${(if (kind == RingKind.PAYMENT) RingKind.TASK else kind).name}:$key"

    /** What rings, by its tag: HiOS may close Loopd meanwhile. */
    private fun kept(context: Context) = context.getSharedPreferences("rings", Context.MODE_PRIVATE)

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
        fun words(button: Int, label: Int, text: String) {
            setImageViewBitmap(label, pictureOf(context, text, 15f, INK))
            setContentDescription(button, text)
        }
        words(R.id.ring_stop, R.id.ring_stop_label, "Stop")
        setOnClickPendingIntent(R.id.ring_snooze, button(context, RingReceiver.ACTION_SNOOZE, item))
        setOnClickPendingIntent(R.id.ring_stop, button(context, RingReceiver.ACTION_STOP, item))
        if (item.act == null) {
            setViewVisibility(R.id.ring_act, View.GONE)
        } else {
            words(R.id.ring_act, R.id.ring_act_label, item.act)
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

    fun locked(context: Context): Boolean = context.getSystemService(KeyguardManager::class.java).isKeyguardLocked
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
            action.startsWith(ACTION_OVER) -> if (item.endsAt > System.currentTimeMillis()) Rings.silence(context, item) else Rings.over(context)
            // On a locked phone it only goes quiet: its notification has a
            // Done that asks to unlock.
            action.startsWith(ACTION_ACT) -> if (Rings.locked(context)) Rings.silence(context, item) else Rings.act(context, item)
        }
    }

    companion object {
        const val ACTION_SNOOZE = "com.pursoth.loopd.ring.snooze"
        const val ACTION_STOP = "com.pursoth.loopd.ring.stop"
        const val ACTION_OVER = "com.pursoth.loopd.ring.over"
        const val ACTION_ACT = "com.pursoth.loopd.ring.act"
    }
}
