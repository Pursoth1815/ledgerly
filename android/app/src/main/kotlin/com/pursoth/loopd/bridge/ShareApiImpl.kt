package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import com.pursoth.loopd.share.ShareActivity
import com.pursoth.loopd.share.SharedText

/** Pigeon host implementation of [ShareApi]. */
class ShareApiImpl(private val activity: Activity) : ShareApi {
    override fun takeText(): SharedTextInfo? = SharedText.take()?.let { SharedTextInfo(it.text, it.selected) }

    /** Opens Android's share sheet. The owner picks where it goes, if anywhere. */
    override fun shareText(text: String) {
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        // Loopd reads shared bank messages, so it is not a place to send this.
        val loopd = arrayOf(ComponentName(activity, ShareActivity::class.java))
        activity.startActivity(Intent.createChooser(send, null).putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS, loopd))
    }
}
