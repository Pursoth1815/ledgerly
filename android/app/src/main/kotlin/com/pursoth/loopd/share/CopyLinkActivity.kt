package com.pursoth.loopd.share

import android.app.Activity
import android.os.Bundle

/**
 * Copies the link of an entry in the icon's menu, and shows nothing. Loopd
 * itself does not open, so App lock does not ask (owner, 27 Dec 2026).
 */
class CopyLinkActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            intent.getStringExtra(LINK)?.let { CopyLinks.copy(this, it, private = false) }
        }
        finish()
    }

    companion object {
        const val LINK = "link"
    }
}
