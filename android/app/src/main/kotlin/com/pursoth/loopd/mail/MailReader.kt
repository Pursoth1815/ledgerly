package com.pursoth.loopd.mail

import com.pursoth.loopd.bridge.MailConnectResult
import com.pursoth.loopd.bridge.MailFetchResult

/**
 * Reads bank alert emails, and BookMyShow's and District's booking emails,
 * from the owner's Gmail (ADR 0019 and 0023). Only the personal build has one ([MailFlavor]); the store build has none, no
 * IMAP code and no internet permission (ADR 0017).
 */
interface MailReader {
    fun connect(address: String, appPassword: String): MailConnectResult

    fun fetch(address: String, uidValidity: Long, lastUid: Long): MailFetchResult

    fun hasPassword(address: String): Boolean

    fun forget(address: String)

    /** A show's picture from its app's picture server, or null (ADR 0023). */
    fun picture(url: String): ByteArray?

    /** District's public movies page, or null (ADR 0023). */
    fun moviePage(): String?
}
