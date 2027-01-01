package com.pursoth.loopd.share

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import com.pursoth.loopd.LoopdActivity

/**
 * Something to do in Loopd, asked for from outside it. It shows nothing and
 * opens the Loopd that is already there, as [ShareActivity] does: Android
 * clears the task of an activity opened from the icon's menu, and that must
 * never be Loopd's own (ADR 0013).
 */
abstract class AskActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            asked = javaClass
            startActivity(
                Intent(this, LoopdActivity::class.java).addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                ),
            )
        }
        finish()
    }

    companion object {
        /** The last one tapped; an earlier one is forgotten. */
        private var asked: Class<out AskActivity>? = null

        /** True once after a tap on [what], however long App lock takes. */
        fun take(what: Class<out AskActivity>): Boolean = (asked == what).also { if (it) asked = null }
    }
}

/** "Add expense" in the icon's menu (owner, 30 Dec 2026). */
class AddExpenseActivity : AskActivity()

/** "Speak" in the icon's menu, and the quick settings tile (canvas 42g; owner, 1 Jan 2027). */
class SpeakActivity : AskActivity()
