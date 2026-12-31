package com.pursoth.loopd.share

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import com.pursoth.loopd.LoopdActivity

/**
 * "Add expense" in the icon's menu (owner, 30 Dec 2026). It shows nothing and
 * opens the Loopd that is already there, as [ShareActivity] does: Android
 * clears the task of an activity opened from that menu, and that must never
 * be Loopd's own (ADR 0013).
 */
class AddExpenseActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            asked = true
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
        private var asked = false

        /** True once after a tap, however long App lock takes. */
        fun take(): Boolean = asked.also { asked = false }
    }
}
