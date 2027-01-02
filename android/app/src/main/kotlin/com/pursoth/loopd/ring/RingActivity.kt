package com.pursoth.loopd.ring

import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.TextUtils
import android.view.Gravity
import android.view.RoundedCorner
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import com.pursoth.loopd.R
import com.pursoth.loopd.background.IdleExit
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

/**
 * The alarm screen (mockup 43a to 43e): the time, the reminder as the thing
 * it is about, Snooze, Stop and Done, and round the phone a line that runs
 * out over the minute it rings. Android opens it over the lock screen. It
 * sounds while it is open ([RingSound]), and its notification ([Rings]) when not.
 *
 * Plain views, not Flutter: it must be there at once, without Loopd's
 * database or its lock.
 */
class RingActivity : Activity() {
    private val handler = Handler(Looper.getMainLooper())
    private val check = Runnable { showNext() }
    private var shown: RingItem? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        // Through the decor view, which this makes: the window has none yet, and its own getter crashes then.
        window.decorView.windowInsetsController?.hide(WindowInsets.Type.systemBars())
        showNext()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        showNext()
    }

    override fun onStart() {
        super.onStart()
        IdleExit.ringing = true
        Rings.onChange = { handler.post(check) }
        Rings.screenOpened(this)
        showNext()
    }

    override fun onStop() {
        super.onStop()
        handler.removeCallbacks(check)
        Rings.onChange = null
        Rings.screenLeft(this)
        IdleExit.ringing = RingSound.playing
        IdleExit.poke(this)
    }

    /** The newest one still ringing; none left closes the screen. */
    private fun showNext() {
        Rings.over(this)
        val item = Rings.active(this).firstOrNull()
        if (item == null) {
            finishAndRemoveTask()
            return
        }
        handler.removeCallbacks(check)
        handler.postDelayed(check, item.endsAt - System.currentTimeMillis() + 50)
        if (item != shown) {
            shown = item
            setContentView(screen(item))
        }
    }

    /** Done and Paid ask to unlock first; not unlocked, the reminder's notification stays. */
    private fun act(item: RingItem) {
        val keyguard = getSystemService(KeyguardManager::class.java)
        if (!keyguard.isKeyguardLocked) return Rings.act(this, item)
        // The screen waits for the answer.
        Rings.onChange = null
        handler.removeCallbacks(check)
        Rings.silence(this, item)
        keyguard.requestDismissKeyguard(
            this,
            object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() {
                    Rings.act(this@RingActivity, item)
                    done()
                }

                override fun onDismissCancelled() = done()
                override fun onDismissError() = done()

                private fun done() {
                    Rings.onChange = { handler.post(check) }
                    showNext()
                }
            },
        )
    }

    private fun screen(item: RingItem): View {
        val time = RingItem.clock(Rings.minuteOf(item.at))
        val clock = LinearLayout(this).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            isBaselineAligned = true
            contentDescription = time
            addView(words(time.substringBefore(' '), 80f, BOLD).apply { letterSpacing = -0.04f })
            addView(words(time.substringAfter(' '), 25f, BOLD).apply { setPadding(dp(7), 0, 0, 0) })
        }
        val day = Instant.ofEpochMilli(item.at).atZone(ZoneId.systemDefault())
            .format(DateTimeFormatter.ofPattern("EEEE d MMMM", Locale.ENGLISH))
        val card = RingCard(this, item)
        val buttons = LinearLayout(this).apply {
            gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
            fun add(view: View) = addView(view, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
            if (item.act == null) setPadding(dp(44), 0, dp(44), 0)
            add(
                knob(R.drawable.ring_snooze, "Snooze", item.snoozeText, 0xFF22252E.toInt(), WHITE, 76) {
                    Rings.snooze(this@RingActivity, item)
                },
            )
            add(knob(R.drawable.ring_stop, "Stop", "", WHITE, INK, 96) { Rings.stop(this@RingActivity, item) })
            if (item.act != null) add(knob(R.drawable.ring_tick, item.act, "", item.kind.colour, INK, 76) { act(item) })
        }
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            clipChildren = false
            clipToPadding = false
            setPadding(dp(20), dp(64), dp(20), dp(44))
            addView(clock, MATCH_PARENT, WRAP_CONTENT)
            addView(words(day, 17f, SEMI, GREY), WRAP_CONTENT, WRAP_CONTENT)
            addView(
                FrameLayout(this@RingActivity).apply {
                    clipChildren = false
                    addView(card, FrameLayout.LayoutParams(card.wide, WRAP_CONTENT, Gravity.CENTER))
                },
                LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f),
            )
            addView(buttons, MATCH_PARENT, WRAP_CONTENT)
        }
        return FrameLayout(this).apply {
            setBackgroundColor(0xFF000000.toInt())
            addView(column, MATCH_PARENT, MATCH_PARENT)
            addView(RingEdge(this@RingActivity, item), MATCH_PARENT, MATCH_PARENT)
        }
    }

    private fun knob(icon: Int, label: String, sub: String, fill: Int, ink: Int, size: Int, onTap: () -> Unit) =
        LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            contentDescription = if (sub.isEmpty()) label else "$label, $sub"
            accessibilityDelegate = object : View.AccessibilityDelegate() {
                override fun onInitializeAccessibilityNodeInfo(host: View, info: android.view.accessibility.AccessibilityNodeInfo) {
                    super.onInitializeAccessibilityNodeInfo(host, info)
                    info.className = Button::class.java.name
                }
            }
            val round = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(fill)
            }
            addView(
                ImageView(context).apply {
                    setImageResource(icon)
                    imageTintList = ColorStateList.valueOf(ink)
                    background = RippleDrawable(ColorStateList.valueOf(0x40808080), round, null)
                    val inside = dp(size * 28 / 100)
                    setPadding(inside, inside, inside, inside)
                },
                dp(size),
                dp(size),
            )
            addView(words(label, 16f, EXTRA).apply { setPadding(0, dp(12), 0, 0) }, WRAP_CONTENT, WRAP_CONTENT)
            addView(words(sub, 14f, SEMI, GREY), WRAP_CONTENT, WRAP_CONTENT)
            setOnClickListener { onTap() }
        }
}

private const val WHITE = 0xFFF3F5F9.toInt()
private const val GREY = 0xFFB6BCC9.toInt()
internal const val INK = 0xFF07080D.toInt()
/** A short shake, then a rest. */
private val ROCK = listOf(0f, -1.6f, 1.6f, -1.6f, 1.6f, 0f, 0f, 0f, 0f, 0f, 0f)
private const val SEMI = "SemiBold"
private const val BOLD = "Bold"
private const val EXTRA = "ExtraBold"

private fun Context.dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

/** Loopd's own type, from Flutter's assets. Large text grows it, up to a point: the card must fit. */
private fun Context.words(text: String, size: Float, weight: String, colour: Int = WHITE) = TextView(this).apply {
    this.text = text
    includeFontPadding = false
    setTextColor(colour)
    val scale = resources.configuration.fontScale.coerceIn(1f, 1.2f)
    setTextSize(android.util.TypedValue.COMPLEX_UNIT_DIP, size * scale)
    typeface = runCatching {
        Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/plus_jakarta_sans/PlusJakartaSans-$weight.ttf")
    }.getOrDefault(Typeface.DEFAULT_BOLD)
    fontFeatureSettings = "tnum"
}

/** The line round the phone: what is left of the minute, run out from the end. */
private class RingEdge(context: Context, private val item: RingItem) : View(context) {
    private val line = Path()
    private val left = Path()
    private val measure = PathMeasure()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }

    init {
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        val inset = context.dp(3).toFloat()
        // The phone's own corners, so the line follows its glass.
        val corner = display?.getRoundedCorner(RoundedCorner.POSITION_TOP_LEFT)?.radius?.takeIf { it > 0 } ?: context.dp(34)
        val r = (corner - inset).coerceAtLeast(inset)
        val (right, bottom) = w - inset to h - inset
        line.rewind()
        line.moveTo(w / 2f, inset)
        line.lineTo(right - r, inset)
        line.arcTo(right - 2 * r, inset, right, inset + 2 * r, -90f, 90f, false)
        line.lineTo(right, bottom - r)
        line.arcTo(right - 2 * r, bottom - 2 * r, right, bottom, 0f, 90f, false)
        line.lineTo(inset + r, bottom)
        line.arcTo(inset, bottom - 2 * r, inset + 2 * r, bottom, 90f, 90f, false)
        line.lineTo(inset, inset + r)
        line.arcTo(inset, inset, inset + 2 * r, inset + 2 * r, 180f, 90f, false)
        line.close()
        measure.setPath(line, false)
    }

    override fun onDraw(canvas: Canvas) {
        paint.color = 0x1AFFFFFF
        paint.strokeWidth = context.dp(3).toFloat()
        canvas.drawPath(line, paint)
        val share = (item.endsAt - System.currentTimeMillis()).toFloat() / RingItem.RING_MILLIS
        if (share <= 0) return
        left.rewind()
        measure.getSegment(0f, measure.length * share.coerceAtMost(1f), left, true)
        paint.color = item.kind.colour
        paint.strokeWidth = context.dp(5).toFloat()
        canvas.drawPath(left, paint)
        postInvalidateOnAnimation()
    }
}

/** The reminder as the thing it is about: a slip, a bill, a ticket, a card or a document. */
private class RingCard(context: Context, private val item: RingItem) : LinearLayout(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val dots = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = INK
        style = Paint.Style.STROKE
        strokeWidth = context.dp(2).toFloat()
        strokeCap = Paint.Cap.ROUND
        pathEffect = android.graphics.DashPathEffect(floatArrayOf(1f, context.dp(8).toFloat()), 0f)
    }
    private val path = Path()
    private val corner = context.dp(28).toFloat()

    /** Where the bill folds and the ticket tears. */
    private var tear: View? = null

    val wide: Int = context.dp(if (item.kind == RingKind.DOCUMENT) 250 else 326)

    init {
        orientation = VERTICAL
        setWillNotDraw(false)
        val side = context.dp(26)
        setPadding(side, side, side, side)
        rotation = when (item.kind) {
            RingKind.TASK -> -3f
            RingKind.PAYMENT -> 2f
            RingKind.TRIP -> -2f
            RingKind.BILL -> -4f
            RingKind.DOCUMENT -> 3f
        }
        val title = context.words(item.title, if (item.kind == RingKind.DOCUMENT) 35f else 37f, EXTRA, INK).apply {
            letterSpacing = -0.025f
            setLineSpacing(0f, 1.02f)
            maxLines = 4
            ellipsize = TextUtils.TruncateAt.END
        }
        val above = item.above?.let { small(it) }
        val below = item.below?.let { small(it) }
        when (item.kind) {
            RingKind.TASK -> {
                space(74) // the box to tick
                addView(title)
                below?.let { add(it, 10) }
            }
            RingKind.PAYMENT -> {
                above?.let(::addView)
                add(title, 8)
                tearHere()
                val foot = LinearLayout(context).apply {
                    gravity = Gravity.CENTER_VERTICAL
                    addView(context.words("₹", 30f, EXTRA, INK).apply { setPadding(0, 0, context.dp(14), 0) })
                    below?.let(::addView)
                }
                addView(foot)
                space(12)
            }
            RingKind.TRIP -> {
                if (above != null) {
                    val line = LinearLayout(context).apply {
                        gravity = Gravity.CENTER_VERTICAL
                        addView(
                            ImageView(context).apply {
                                setImageResource(R.drawable.ring_train)
                                imageTintList = ColorStateList.valueOf(INK)
                            },
                            context.dp(26),
                            context.dp(26),
                        )
                        addView(above.apply { setPadding(context.dp(10), 0, 0, 0) })
                    }
                    addView(line)
                }
                add(title, if (above == null) 0 else 14)
                tearHere()
                addView(small("Booking opens"))
                val foot = LinearLayout(context).apply {
                    addView(context.words(item.opens.orEmpty(), 36f, EXTRA, INK), LayoutParams(0, WRAP_CONTENT, 1f))
                    item.soon?.let { addView(small(it)) }
                }
                addView(foot)
            }
            RingKind.BILL -> {
                space(84) // the chip
                addView(title)
            }
            RingKind.DOCUMENT -> {
                space(104) // its lines and the folded corner
                addView(title)
                below?.let { add(it, 10) }
            }
        }
    }

    private val rock = ObjectAnimator.ofFloat(this, ROTATION, *ROCK.map { rotation + it }.toFloatArray()).apply {
        duration = 1800
        repeatCount = ValueAnimator.INFINITE
    }

    /** It rocks as an alarm clock does, unless the phone's animations are off. */
    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (ValueAnimator.areAnimatorsEnabled()) rock.start()
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        rock.cancel()
    }

    private fun small(text: String) = context.words(text, 16f, BOLD, INK).apply { setLineSpacing(0f, 1.15f) }

    private fun add(view: View, top: Int) =
        addView(view, LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply { topMargin = context.dp(top) })

    private fun space(height: Int) = addView(View(context), MATCH_PARENT, context.dp(height))

    private fun tearHere() {
        tear = View(context).also { addView(it, MATCH_PARENT, context.dp(46)) }
    }

    override fun onDraw(canvas: Canvas) {
        val (w, h) = width.toFloat() to height.toFloat()
        val fold = tear?.let { it.top + it.height / 2f }
        val d = resources.displayMetrics.density
        if (item.kind == RingKind.TASK) {
            // Another slip under it.
            paint.color = 0xFF2C4E7C.toInt()
            canvas.save()
            canvas.rotate(6f, w / 2, h / 2)
            canvas.drawRoundRect(0f, 0f, w, h, corner, corner, paint)
            canvas.restore()
        }
        path.rewind()
        when (item.kind) {
            RingKind.TASK, RingKind.BILL -> path.addRoundRect(0f, 0f, w, h, corner, corner, Path.Direction.CW)
            RingKind.PAYMENT -> {
                // A bill, torn off at the bottom.
                val teeth = 20
                val step = w / teeth
                val deep = 11 * d
                path.moveTo(0f, corner)
                path.arcTo(0f, 0f, 2 * corner, 2 * corner, 180f, 90f, false)
                path.arcTo(w - 2 * corner, 0f, w, 2 * corner, -90f, 90f, false)
                path.lineTo(w, h - deep)
                for (i in 0 until teeth) {
                    path.lineTo(w - (i + 0.5f) * step, h)
                    path.lineTo(w - (i + 1) * step, h - deep)
                }
                path.close()
            }
            RingKind.TRIP -> {
                path.addRoundRect(0f, 0f, w, h, corner, corner, Path.Direction.CW)
                val holes = Path()
                val r = 17 * d
                holes.addCircle(0f, fold!!, r, Path.Direction.CW)
                holes.addCircle(w, fold, r, Path.Direction.CW)
                path.op(holes, Path.Op.DIFFERENCE)
            }
            RingKind.DOCUMENT -> {
                val cut = 68 * d
                path.moveTo(0f, corner)
                path.arcTo(0f, 0f, 2 * corner, 2 * corner, 180f, 90f, false)
                path.lineTo(w - cut, 0f)
                path.lineTo(w, cut)
                path.arcTo(w - 2 * corner, h - 2 * corner, w, h, 0f, 90f, false)
                path.arcTo(0f, h - 2 * corner, 2 * corner, h, 90f, 90f, false)
                path.close()
            }
        }
        paint.color = item.kind.colour
        canvas.drawPath(path, paint)
        if (fold != null) canvas.drawLine(28 * d, fold, w - 28 * d, fold, dots)
        detail(canvas, w, d)
    }

    /** The box to tick, the card's chip, or the document's lines and folded corner. */
    private fun detail(canvas: Canvas, w: Float, d: Float) {
        val ink = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = INK }
        when (item.kind) {
            RingKind.TASK -> {
                ink.style = Paint.Style.STROKE
                ink.strokeWidth = 4 * d
                canvas.drawRoundRect(28 * d, 28 * d, 70 * d, 70 * d, 13 * d, 13 * d, ink)
            }
            RingKind.BILL -> {
                canvas.drawRoundRect(26 * d, 26 * d, 76 * d, 64 * d, 9 * d, 9 * d, ink)
                ink.color = item.kind.colour
                ink.strokeWidth = 2.5f * d
                for (x in listOf(43f, 59f)) canvas.drawLine(x * d, 26 * d, x * d, 64 * d, ink)
                for (y in listOf(39f, 51f)) {
                    canvas.drawLine(26 * d, y * d, 43 * d, y * d, ink)
                    canvas.drawLine(59 * d, y * d, 76 * d, y * d, ink)
                }
            }
            RingKind.DOCUMENT -> {
                ink.alpha = 107
                val cut = 68 * d
                val r = 22 * d
                val flap = Path().apply {
                    moveTo(w - cut, 0f)
                    lineTo(w - cut, cut - r)
                    arcTo(w - cut, cut - 2 * r, w - cut + 2 * r, cut, 180f, -90f, false)
                    lineTo(w, cut)
                    close()
                }
                canvas.drawPath(flap, ink)
                ink.alpha = 128
                ink.strokeWidth = 7 * d
                ink.strokeCap = Paint.Cap.ROUND
                canvas.drawLine(28 * d, 46 * d, 126 * d, 46 * d, ink)
                canvas.drawLine(28 * d, 68 * d, 96 * d, 68 * d, ink)
            }
            else -> Unit
        }
    }
}
