package com.pursoth.loopd.journeys

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.content.Context
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.pursoth.loopd.R
import kotlin.math.ceil

/**
 * Draws the two journey notifications (mockup T8, lock screen 7): a
 * coloured train or bus card under Android's own top row, with a countdown
 * that Android keeps ticking while HiOS has Loopd frozen. Nothing in them is
 * logged.
 *
 * - The reminder shows the route and the countdown only (owner, 7 Dec 2026).
 *   A bus adds Call conductor once its travel-day SMS has come.
 * - The ticket adds the coach, berth and PNR, Show ticket and Done. It is
 *   ongoing, so it can't be swiped away while the phone is locked.
 * - A lock screen that hides sensitive content shows the card without the
 *   ticket's details or any button.
 */
class JourneyNotices(context: Context) {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    fun showing(): Set<String> = manager.activeNotifications
        .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
        .map { it.tag.removePrefix(TAG) }
        .toSet()

    fun remove(tripId: String) = manager.cancel(TAG + tripId, NOTICE_ID)

    fun draw(record: JourneyRecord, departAt: Long, left: Boolean, alert: Boolean) {
        createChannel()
        val tag = TAG + record.tripId
        val ticket = record.ticket == Stage.SHOWN
        // Drawn again quietly, it keeps the time it first came.
        val postedAt = manager.activeNotifications.firstOrNull { it.tag == tag && it.id == NOTICE_ID }
            ?.notification?.`when`
            ?.takeUnless { alert }
            ?: System.currentTimeMillis()
        val builder = base(record, departAt, left, full = ticket, buttons = true)
            .setWhen(postedAt)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(base(record, departAt, left, full = false, buttons = false).setWhen(postedAt).build())
            .setContentIntent(Journeys.open(context, record.tripId, show = false))
            .setDeleteIntent(Journeys.broadcast(context, JourneyReceiver.ACTION_SWIPED, record.tripId))
            .setCategory(if (ticket) Notification.CATEGORY_EVENT else Notification.CATEGORY_REMINDER)
            // The ticket stays until Done: it can't be swiped while locked.
            .setOngoing(ticket)
            .setOnlyAlertOnce(!alert)
            // Drawn again quietly, such as after a restart or at departure:
            // a group whose alerts go only to its summary, which it never
            // has, makes no sound (as AndroidX's setSilent does).
            .setGroup(GROUP)
            .setGroupAlertBehavior(if (alert) Notification.GROUP_ALERT_ALL else Notification.GROUP_ALERT_SUMMARY)
        manager.notify(tag, NOTICE_ID, builder.build())
    }

    /**
     * The parts both versions share. [full] adds the ticket's details;
     * [buttons] its buttons, or the reminder's Call conductor.
     */
    private fun base(record: JourneyRecord, departAt: Long, left: Boolean, full: Boolean, buttons: Boolean) =
        Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(ACCENT)
            .setSubText("Travel")
            .setShowWhen(true)
            .setContentTitle(title(record, left))
            .setContentText(record.route)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(small(record, departAt, left))
            .setCustomBigContentView(big(record, departAt, left, full, buttons))

    /** What TalkBack and a watch read: "Train 12653 leaves at 23:30". */
    private fun title(record: JourneyRecord, left: Boolean): String {
        val what = record.kicker.lowercase().replaceFirstChar { it.uppercase() }
        return "$what ${if (left) "left" else "leaves"} at ${record.departText}"
    }

    private fun small(record: JourneyRecord, departAt: Long, left: Boolean) =
        RemoteViews(context.packageName, R.layout.journey_small).apply {
            paintCard(this, record.train)
            setTextViewText(R.id.journey_route, record.route)
            countdown(this, departAt, left, format = "Leaves in %s", leftText = "Left at ${record.departText}")
        }

    private fun big(record: JourneyRecord, departAt: Long, left: Boolean, full: Boolean, buttons: Boolean) =
        RemoteViews(context.packageName, R.layout.journey_big).apply {
            paintCard(this, record.train)
            setImageViewResource(R.id.journey_pattern, if (record.train) R.drawable.journey_rail else R.drawable.journey_road)
            setTextViewText(R.id.journey_kicker, "${record.kicker} · ${if (left) "LEFT AT" else "LEAVES IN"}")
            countdown(this, departAt, left, format = null, leftText = record.departText)
            setTextViewText(R.id.journey_route, record.route)
            setTextViewText(R.id.journey_detail, record.detail)
            cells(this, if (full) record else null)
            val call = record.conductor?.takeIf { !record.train && !full && buttons }
            if (full && buttons) {
                setViewVisibility(R.id.journey_actions, View.VISIBLE)
                solidButton(context, this, "Show ticket", if (record.train) TRAIN_INK else BUS_INK)
                setTextViewText(R.id.journey_done, "Done")
                setOnClickPendingIntent(R.id.journey_show, Journeys.open(context, record.tripId, show = true))
                setOnClickPendingIntent(
                    R.id.journey_done,
                    Journeys.broadcast(context, JourneyReceiver.ACTION_DONE, record.tripId),
                )
            } else if (call != null) {
                // One glass button across the card (T8).
                setViewVisibility(R.id.journey_actions, View.VISIBLE)
                setViewVisibility(R.id.journey_show, View.GONE)
                setViewLayoutMargin(R.id.journey_done, RemoteViews.MARGIN_START, 0f, TypedValue.COMPLEX_UNIT_DIP)
                setTextViewText(R.id.journey_done, "Call conductor")
                setOnClickPendingIntent(R.id.journey_done, Journeys.dial(context, call))
            } else {
                setViewVisibility(R.id.journey_actions, View.GONE)
            }
        }

    /**
     * Android's own countdown timer, so it ticks with Loopd frozen. Once it
     * has left, the departure time instead.
     */
    private fun countdown(views: RemoteViews, departAt: Long, left: Boolean, format: String?, leftText: String) {
        if (left) {
            views.setViewVisibility(R.id.journey_countdown, View.GONE)
            views.setViewVisibility(R.id.journey_left, View.VISIBLE)
            views.setTextViewText(R.id.journey_left, leftText)
            return
        }
        val base = SystemClock.elapsedRealtime() + (departAt - System.currentTimeMillis())
        views.setViewVisibility(R.id.journey_left, View.GONE)
        views.setViewVisibility(R.id.journey_countdown, View.VISIBLE)
        views.setChronometer(R.id.journey_countdown, base, format, true)
        views.setChronometerCountDown(R.id.journey_countdown, true)
    }

    /** The coach, berth and PNR; none on the reminder. The third is in monospace. */
    private fun cells(views: RemoteViews, record: JourneyRecord?) {
        val slots = listOf(
            Triple(R.id.journey_cell1, R.id.journey_cell1_label, R.id.journey_cell1_value),
            Triple(R.id.journey_cell2, R.id.journey_cell2_label, R.id.journey_cell2_value),
        )
        val shown = record?.cells.orEmpty().take(slots.size)
        val reference = record?.reference
        if (shown.isEmpty() && reference == null) {
            views.setViewVisibility(R.id.journey_cells, View.GONE)
            return
        }
        views.setViewVisibility(R.id.journey_cells, View.VISIBLE)
        slots.forEachIndexed { index, (box, label, value) ->
            val cell = shown.getOrNull(index)
            views.setViewVisibility(box, if (cell == null) View.GONE else View.VISIBLE)
            if (cell != null) {
                views.setTextViewText(label, cell.label)
                views.setTextViewText(value, cell.value)
            }
        }
        views.setViewVisibility(R.id.journey_cell3, if (reference == null) View.GONE else View.VISIBLE)
        if (reference != null) {
            views.setTextViewText(R.id.journey_cell3_label, reference.label)
            views.setTextViewText(R.id.journey_cell3_value, reference.value)
        }
    }

    /** One channel: each notification sounds once when it comes. */
    fun createChannel() = manager.createNotificationChannel(
        NotificationChannel(CHANNEL, "Journey reminders", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "The reminder 2 hours before a trip, and the ticket 15 minutes before"
        },
    )

    companion object {
        private const val TAG = "journey:"
        private const val NOTICE_ID = 3
        private const val CHANNEL = "journeys"
        internal const val GROUP = "loopd.journeys"
        internal const val ACCENT = 0xFF4338CA.toInt()
        internal const val TRAIN_INK = 0xFF312E81.toInt()
        internal const val BUS_INK = 0xFF1E3A8A.toInt()
    }
}

/**
 * The white button's words, drawn as a picture in [ink] (see journey_big):
 * 14 sp bold, so they follow the phone's text size like the other buttons.
 */
internal fun solidButton(context: Context, views: RemoteViews, text: String, ink: Int) {
    val metrics = context.resources.displayMetrics
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ink
        textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, 14f, metrics)
        typeface = Typeface.create("sans-serif", Typeface.BOLD)
    }
    val font = paint.fontMetrics
    val width = ceil(paint.measureText(text)).toInt().coerceAtLeast(1)
    val height = ceil(font.descent - font.ascent).toInt().coerceAtLeast(1)
    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    Canvas(bitmap).drawText(text, 0f, -font.ascent, paint)
    views.setImageViewBitmap(R.id.journey_show_label, bitmap)
    views.setContentDescription(R.id.journey_show, text)
}

/** A train in indigo and violet, a bus in blue and indigo. */
internal fun paintCard(views: RemoteViews, train: Boolean) {
    views.setInt(R.id.journey_card, "setBackgroundResource", if (train) R.drawable.journey_train_bg else R.drawable.journey_bus_bg)
    views.setImageViewResource(R.id.journey_icon, if (train) R.drawable.journey_train else R.drawable.journey_bus)
}
