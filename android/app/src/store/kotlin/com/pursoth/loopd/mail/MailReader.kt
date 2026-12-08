package com.pursoth.loopd.mail

import android.content.ComponentName
import android.content.Context
import com.pursoth.loopd.bridge.MailNotice

/**
 * The store build never reads notifications (ADR 0017): it has no reader,
 * and this answers that nothing is available.
 */
object MailReader {
    var onScreen: Boolean = false

    var onChange: (() -> Unit)? = null

    fun available(): Boolean = false

    fun component(context: Context): ComponentName? = null

    fun access(context: Context): Boolean = false

    fun isConnected(): Boolean = false

    fun reconnect(context: Context) {}

    fun release() {}

    fun read(addresses: Set<String>): List<MailNotice> = emptyList()
}
