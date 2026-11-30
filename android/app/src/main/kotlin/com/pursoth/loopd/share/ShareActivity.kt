package com.pursoth.loopd.share

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import com.pursoth.loopd.MainActivity

/**
 * Takes text shared from another app, then opens Loopd. It shows nothing.
 *
 * Android can start the app that receives a share inside the sharing app's
 * own task. [MainActivity] there would be a second Loopd, with a second
 * database writer (ADR 0013). So the share comes here, and this always opens
 * the Loopd that is already there, as a notification does. The text stays in
 * memory: it is never put in the intent that opens Loopd.
 */
class ShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val isText = intent?.action == Intent.ACTION_SEND && intent.type == "text/plain"
        val text = if (isText) intent.getCharSequenceExtra(Intent.EXTRA_TEXT) else null
        if (savedInstanceState == null && SharedText.keep(text)) {
            startActivity(
                Intent(this, MainActivity::class.java).addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                ),
            )
        }
        finish()
    }
}
