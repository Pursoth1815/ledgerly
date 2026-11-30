package com.pursoth.loopd.bridge

import com.pursoth.loopd.share.SharedText

/** Pigeon host implementation of [ShareApi]. */
class ShareApiImpl : ShareApi {
    override fun takeText(): String? = SharedText.take()
}
