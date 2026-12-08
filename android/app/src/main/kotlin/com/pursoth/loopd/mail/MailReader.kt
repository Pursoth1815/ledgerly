package com.pursoth.loopd.mail

import com.pursoth.loopd.bridge.MailConnectResult
import com.pursoth.loopd.bridge.MailFetchResult

/**
 * Reads bank alert emails from the owner's Gmail (Phase 6, ADR 0019). Only
 * the personal build has one ([MailFlavor]); the store build has none, no
 * IMAP code and no internet permission (ADR 0017).
 */
interface MailReader {
    fun connect(address: String, appPassword: String): MailConnectResult

    fun fetch(address: String, uidValidity: Long, lastUid: Long): MailFetchResult

    fun hasPassword(address: String): Boolean

    fun forget(address: String)
}
