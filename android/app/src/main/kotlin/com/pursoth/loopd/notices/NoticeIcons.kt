package com.pursoth.loopd.notices

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import com.pursoth.loopd.R
import com.pursoth.loopd.bridge.NoticeTone

/**
 * The big circle on a payment notification (owner, 30 Nov 2026): a dark icon
 * on a bright circle, the same in both themes. It is Android's own large
 * icon, so it needs no layout of its own.
 */
object NoticeIcons {
    fun circle(tone: NoticeTone): Int = when (tone) {
        NoticeTone.READY -> 0xFF34D399.toInt()
        NoticeTone.REVIEW -> 0xFFFF9F5A.toInt()
        NoticeTone.MONEY_IN, NoticeTone.TRANSFER -> 0xFF8FA6FF.toInt()
        NoticeTone.CASH -> 0xFF38BDF8.toInt()
        NoticeTone.CARD_BILL -> 0xFFC4A5FF.toInt()
    }

    /** A hint for the buttons' colour; Android adjusts it to be readable, or ignores it. */
    fun accent(tone: NoticeTone): Int = when (tone) {
        NoticeTone.READY -> 0xFF047857.toInt()
        NoticeTone.REVIEW -> 0xFFB03A0A.toInt()
        NoticeTone.MONEY_IN, NoticeTone.TRANSFER -> 0xFF3B5BDB.toInt()
        NoticeTone.CASH -> 0xFF0369A1.toInt()
        NoticeTone.CARD_BILL -> 0xFF6D28D9.toInt()
    }

    private fun glyph(tone: NoticeTone): Int = when (tone) {
        NoticeTone.READY -> R.drawable.notice_tick
        NoticeTone.REVIEW -> R.drawable.notice_question
        NoticeTone.MONEY_IN -> R.drawable.notice_money_in
        NoticeTone.CASH -> R.drawable.notice_cash
        NoticeTone.TRANSFER -> R.drawable.notice_transfer
        NoticeTone.CARD_BILL -> R.drawable.notice_card
    }

    /** [small] leaves clear space around it, for the lock screen (36 of 52, N5). */
    fun large(context: Context, tone: NoticeTone, small: Boolean = false): Bitmap {
        val size = context.resources.getDimensionPixelSize(android.R.dimen.notification_large_icon_width)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val middle = size / 2f
        val radius = middle * if (small) 36f / 52f else 1f
        canvas.drawCircle(middle, middle, radius, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = circle(tone) })
        val half = (radius * if (small) 20f / 36f else 30f / 52f).toInt()
        context.getDrawable(glyph(tone))?.run {
            setBounds(middle.toInt() - half, middle.toInt() - half, middle.toInt() + half, middle.toInt() + half)
            draw(canvas)
        }
        return bitmap
    }
}
