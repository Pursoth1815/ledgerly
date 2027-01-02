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
 * Draws the ticket notification (mockups T8 and 29p, lock screen 7): a
 * coloured train, bus or show card under Android's own top row, with a
 * countdown that Android keeps ticking while HiOS has Loopd frozen. Nothing
 * in it is logged.
 *
 * - The ticket has the coach, berth and PNR, or a show's screen, seats and
 *   class, then Show ticket and Done. A bus adds the call button once its
 *   travel-day SMS gave the conductor's number (owner, 28 Dec 2026). It is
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
     * [buttons] its buttons.
     */
    private fun base(record: JourneyRecord, departAt: Long, left: Boolean, full: Boolean, buttons: Boolean) =
        Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(ACCENT)
            .setSubText(if (record.show == null) "Tickets" else "Shows")
            .setShowWhen(true)
            .setContentTitle(title(record, left))
            .setContentText(record.route)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(small(record, departAt, left))
            .setCustomBigContentView(big(record, departAt, left, full, buttons))

    /** What TalkBack and a watch read: "Train 12653 leaves at 23:30". */
    private fun title(record: JourneyRecord, left: Boolean): String {
        if (record.show != null) {
            return "${record.route.substringBeforeLast(" · ")} ${if (left) "started" else "starts"} at ${record.departText}"
        }
        val what = record.kicker.lowercase().replaceFirstChar { it.uppercase() }
        return "$what ${if (left) "left" else "leaves"} at ${record.departText}"
    }

    private fun small(record: JourneyRecord, departAt: Long, left: Boolean) =
        RemoteViews(context.packageName, R.layout.journey_small).apply {
            paintCard(this, record.look)
            setTextViewText(R.id.journey_route, record.route)
            val (leaves, gone) = if (record.show == null) "Leaves in" to "Left at" else "Starts in" to "Started at"
            countdown(this, departAt, left, format = "$leaves %s", leftText = "$gone ${record.departText}")
        }

    private fun big(record: JourneyRecord, departAt: Long, left: Boolean, full: Boolean, buttons: Boolean) =
        RemoteViews(context.packageName, R.layout.journey_big).apply {
            paintCard(this, record.look)
            setImageViewResource(R.id.journey_pattern, record.look.pattern)
            val (leaves, gone) = if (record.show == null) "LEAVES IN" to "LEFT AT" else "STARTS IN" to "STARTED AT"
            setTextViewText(R.id.journey_kicker, "${record.kicker} · ${if (left) gone else leaves}")
            countdown(this, departAt, left, format = null, leftText = record.departText)
            setTextViewText(R.id.journey_route, record.route)
            setTextViewText(R.id.journey_detail, record.detail)
            if (record.show != null) plainCells(this, if (full) record.cells else emptyList()) else cells(this, if (full) record else null)
            if (full && buttons) {
                setViewVisibility(R.id.journey_actions, View.VISIBLE)
                solidButton(context, this, "Show ticket", record.look.ink)
                setTextViewText(R.id.journey_done, "Done")
                setOnClickPendingIntent(R.id.journey_show, Journeys.open(context, record.tripId, show = true))
                setOnClickPendingIntent(
                    R.id.journey_done,
                    Journeys.broadcast(context, JourneyReceiver.ACTION_DONE, record.tripId),
                )
                record.conductor?.takeIf { !record.train }?.let { number ->
                    setViewVisibility(R.id.journey_call, View.VISIBLE)
                    setImageViewBitmap(R.id.journey_call, picture(context, R.drawable.journey_call, 21))
                    setOnClickPendingIntent(R.id.journey_call, Journeys.dial(context, number))
                }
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
        NotificationChannel(CHANNEL, "Ticket reminders", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "A train or bus ticket 15 minutes before it leaves, and a show 30 minutes before it starts"
        },
    )

    companion object {
        private const val TAG = "journey:"
        private const val NOTICE_ID = 3
        private const val CHANNEL = "journeys"
        internal const val GROUP = "loopd.journeys"
        internal const val ACCENT = 0xFF4338CA.toInt()
    }
}

/** A card's colours, icon and pattern, and the ink on its white button. */
internal enum class Look(val card: Int, val icon: Int, val pattern: Int, val ink: Int) {
    /** A train in indigo and violet, a bus in blue and indigo. */
    TRAIN(R.drawable.journey_train_bg, R.drawable.journey_train, R.drawable.journey_rail, 0xFF312E81.toInt()),
    BUS(R.drawable.journey_bus_bg, R.drawable.journey_bus, R.drawable.journey_road, 0xFF1E3A8A.toInt()),

    /** Each app's own colour, as on its ticket (29p). */
    BOOKMYSHOW(R.drawable.journey_bookmyshow_bg, R.drawable.journey_show, R.drawable.journey_film, 0xFF7E1A22.toInt()),
    DISTRICT(R.drawable.journey_district_bg, R.drawable.journey_show, R.drawable.journey_film, 0xFF4C1D95.toInt()),
    ;

    companion object {
        fun trip(train: Boolean) = if (train) TRAIN else BUS
    }
}

private val JourneyRecord.look: Look
    get() = when (show) {
        null -> Look.trip(train)
        "district" -> Look.DISTRICT
        else -> Look.BOOKMYSHOW
    }

/**
 * A drawable as a picture, [size] dp wide, for an icon on white: HiOS's dark
 * mode leaves pictures alone (see [solidButton]).
 */
private fun picture(context: Context, drawable: Int, size: Int): Bitmap {
    val side = ceil(size * context.resources.displayMetrics.density).toInt()
    val bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
    context.getDrawable(drawable)!!.apply { setBounds(0, 0, side, side) }.draw(Canvas(bitmap))
    return bitmap
}

/**
 * The white button's words, drawn as a picture in [ink] (see journey_big):
 * 14 sp bold, so they follow the phone's text size like the other buttons.
 */
internal fun solidButton(context: Context, views: RemoteViews, text: String, ink: Int) {
    views.setImageViewBitmap(R.id.journey_show_label, pictureOf(context, text, 14f, ink))
    views.setContentDescription(R.id.journey_show, text)
}

/** Bold [text], [size] sp, as a picture: HiOS's dark mode lightens dark words on a light button (owner, 8 Dec 2026). */
internal fun pictureOf(context: Context, text: String, size: Float, ink: Int): Bitmap {
    val metrics = context.resources.displayMetrics
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ink
        textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, size, metrics)
        typeface = Typeface.create("sans-serif", Typeface.BOLD)
    }
    val font = paint.fontMetrics
    val width = ceil(paint.measureText(text)).toInt().coerceAtLeast(1)
    val height = ceil(font.descent - font.ascent).toInt().coerceAtLeast(1)
    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    Canvas(bitmap).drawText(text, 0f, -font.ascent, paint)
    return bitmap
}

internal fun paintCard(views: RemoteViews, look: Look) {
    views.setInt(R.id.journey_card, "setBackgroundResource", look.card)
    views.setImageViewResource(R.id.journey_icon, look.icon)
}

/** Up to three plain details: Travel, Booking and Opens, or a show's Screen, Seats and Class. */
internal fun plainCells(views: RemoteViews, cells: List<Cell>) {
    val slots = listOf(
        Triple(R.id.journey_cell1, R.id.journey_cell1_label, R.id.journey_cell1_value),
        Triple(R.id.journey_cell2, R.id.journey_cell2_label, R.id.journey_cell2_value),
        Triple(R.id.journey_cell3, R.id.journey_cell3_label, R.id.journey_cell3_text),
    )
    if (cells.isEmpty()) {
        views.setViewVisibility(R.id.journey_cells, View.GONE)
        return
    }
    views.setViewVisibility(R.id.journey_cells, View.VISIBLE)
    views.setViewVisibility(R.id.journey_cell3_value, View.GONE)
    views.setViewVisibility(R.id.journey_cell3_text, View.VISIBLE)
    slots.forEachIndexed { index, (box, label, value) ->
        val cell = cells.getOrNull(index)
        views.setViewVisibility(box, if (cell == null) View.GONE else View.VISIBLE)
        if (cell != null) {
            views.setTextViewText(label, cell.label)
            views.setTextViewText(value, cell.value)
        }
    }
}
