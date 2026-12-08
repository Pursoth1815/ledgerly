package com.pursoth.loopd.mail

import android.content.Context

/** The store build reads no mail and has no internet permission (ADR 0017, ADR 0019). */
object MailFlavor {
    @Suppress("UNUSED_PARAMETER")
    fun reader(context: Context): MailReader? = null
}
