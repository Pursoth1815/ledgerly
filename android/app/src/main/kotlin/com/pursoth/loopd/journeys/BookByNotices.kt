package com.pursoth.loopd.journeys

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.view.View
import android.widget.RemoteViews
import com.pursoth.loopd.R

/**
 * Draws a planned trip's Book by reminder (mockup T9) on the journey card:
 * "Book today" in large type, the route, the travel day, the booking and
 * when it opens, and I booked it. A tap opens the planned trip. Nothing in
 * it is logged.
 */
class BookByNotices(context: Context) {
    private val context = context.applicationContext
    private val manager = this.context.getSystemService(NotificationManager::class.java)

    fun showing(): Set<String> = manager.activeNotifications
        .filter { it.id == NOTICE_ID && it.tag?.startsWith(TAG) == true }
        .map { it.tag.removePrefix(TAG) }
        .toSet()

    fun remove(tripId: String) = manager.cancel(TAG + tripId, NOTICE_ID)

    fun draw(record: BookByRecord, alert: Boolean, rang: String? = null) {
        createChannel()
        val tag = TAG + record.tripId
        // Drawn again quietly, it keeps the time it first came.
        val postedAt = manager.activeNotifications.firstOrNull { it.tag == tag && it.id == NOTICE_ID }
            ?.notification?.`when`
            ?.takeUnless { alert }
            ?: System.currentTimeMillis()
        val builder = base(record, buttons = true)
            .apply { if (rang != null) setSubText(rang) }
            .setWhen(postedAt)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(base(record, buttons = false).setWhen(postedAt).build())
            .setContentIntent(Journeys.open(context, "trip:" + record.tripId))
            .setDeleteIntent(Journeys.broadcast(context, JourneyReceiver.ACTION_BOOK_SWIPED, record.tripId))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setOnlyAlertOnce(!alert)
            // Quiet when drawn again, as the journey notifications are.
            .setGroup(JourneyNotices.GROUP)
            .setGroupAlertBehavior(if (alert) Notification.GROUP_ALERT_ALL else Notification.GROUP_ALERT_SUMMARY)
        manager.notify(tag, NOTICE_ID, builder.build())
    }

    private fun base(record: BookByRecord, buttons: Boolean) =
        Notification.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notice)
            .setColor(JourneyNotices.ACCENT)
            .setSubText("Tickets")
            .setShowWhen(true)
            .setContentTitle(record.title)
            .setContentText(record.route)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(small(record))
            .setCustomBigContentView(big(record, buttons))

    private fun small(record: BookByRecord) =
        RemoteViews(context.packageName, R.layout.journey_small).apply {
            paintCard(this, Look.trip(record.train))
            setTextViewText(R.id.journey_route, record.route)
            setViewVisibility(R.id.journey_countdown, View.GONE)
            setViewVisibility(R.id.journey_left, View.VISIBLE)
            setTextViewText(R.id.journey_left, record.headline)
        }

    private fun big(record: BookByRecord, buttons: Boolean) =
        RemoteViews(context.packageName, R.layout.journey_big).apply {
            paintCard(this, Look.trip(record.train))
            setImageViewResource(R.id.journey_pattern, Look.trip(record.train).pattern)
            setTextViewText(R.id.journey_kicker, record.kicker)
            setViewVisibility(R.id.journey_countdown, View.GONE)
            setViewVisibility(R.id.journey_left, View.VISIBLE)
            setTextViewText(R.id.journey_left, record.headline)
            setTextViewText(R.id.journey_route, record.route)
            setViewVisibility(R.id.journey_detail, View.GONE)
            plainCells(this, record.cells)
            if (buttons) {
                setViewVisibility(R.id.journey_actions, View.VISIBLE)
                solidButton(context, this, "I booked it", Look.trip(record.train).ink)
                setOnClickPendingIntent(R.id.journey_show, Journeys.open(context, "book:" + record.tripId))
                setViewVisibility(R.id.journey_done, View.GONE)
            } else {
                setViewVisibility(R.id.journey_actions, View.GONE)
            }
        }

    /** Its own channel, so it can be turned off apart from the journey ones. */
    fun createChannel() = manager.createNotificationChannel(
        NotificationChannel(CHANNEL, "Book by reminders", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "A planned trip's reminder to book, on its Book by day"
        },
    )

    companion object {
        private const val TAG = "bookby:"
        private const val NOTICE_ID = 4
        private const val CHANNEL = "book_by"
    }
}
