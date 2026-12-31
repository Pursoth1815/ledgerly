package com.pursoth.loopd.share

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import com.pursoth.loopd.LoopdActivity
import com.pursoth.loopd.bridge.FileApiImpl

/**
 * Takes text, or a ticket PDF or photo, shared from another app, or text
 * chosen with "Save to Loopd" in a text-selection menu, then opens Loopd. It shows nothing. A file is encrypted into Loopd here, while the
 * share still lets Loopd read it; only its id is passed on.
 *
 * Android can start the app that receives a share inside the sharing app's
 * own task. [LoopdActivity] there would be a second Loopd, with a second
 * database writer (ADR 0013). So the share comes here, and this always opens
 * the Loopd that is already there, as a notification does. The text stays in
 * memory: it is never put in the intent that opens Loopd.
 */
class ShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null && take(intent)) {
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

    /** True when something was shared or selected to open Loopd for. */
    private fun take(intent: Intent?): Boolean {
        // "Save to Loopd" in a text-selection menu (Phase 7, part 4). Loopd
        // gives no text back, so the selection is left as it is.
        if (intent?.action == Intent.ACTION_PROCESS_TEXT) {
            return SharedText.keep(intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT), selected = true)
        }
        if (intent?.action != Intent.ACTION_SEND) return false
        val type = intent.type ?: return false
        if (type == "text/plain") return SharedText.keep(intent.getCharSequenceExtra(Intent.EXTRA_TEXT))
        @Suppress("DEPRECATION")
        val file = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM) ?: return false
        FileApiImpl.shared(applicationContext).importShared(file)
        return true
    }
}
