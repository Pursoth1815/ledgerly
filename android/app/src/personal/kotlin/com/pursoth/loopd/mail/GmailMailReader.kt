package com.pursoth.loopd.mail

import com.pursoth.loopd.bridge.MailConnectResult
import com.pursoth.loopd.bridge.MailFetchResult
import com.pursoth.loopd.bridge.MailMessage
import com.pursoth.loopd.bridge.MailProblem
import java.io.IOException
import java.net.NoRouteToHostException
import java.net.SocketException
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import java.security.GeneralSecurityException

/**
 * Reads new bank alert emails (ADR 0019) and BookMyShow booking emails (ADR
 * 0023) from Gmail, read-only.
 * Nothing about an email is logged; only problems reach Dart, by kind.
 */
class GmailMailReader(
    private val passwords: MailPasswords,
    private val imap: GmailImap = GmailImap(),
    private val pictures: ShowPictures = ShowPictures(),
) : MailReader {
    override fun connect(address: String, appPassword: String): MailConnectResult {
        // Google shows the code in groups of four; Gmail wants it without spaces.
        val password = appPassword.filterNot { it.isWhitespace() }
        return try {
            val position = imap.session(address, password) { it.examineAllMail() }
            passwords.save(address, password)
            MailConnectResult(MailProblem.NONE, position.uidValidity, position.uidNext)
        } catch (error: Exception) {
            MailConnectResult(problemOf(error))
        }
    }

    override fun fetch(address: String, uidValidity: Long, lastUid: Long): MailFetchResult {
        val password = passwords.load(address)
            ?: return MailFetchResult(MailProblem.NO_PASSWORD, uidValidity, lastUid, emptyList())
        return try {
            imap.session(address, password) { session -> read(session, uidValidity, lastUid) }
        } catch (error: Exception) {
            MailFetchResult(problemOf(error), uidValidity, lastUid, emptyList())
        }
    }

    private fun read(session: GmailImap.Session, uidValidity: Long, lastUid: Long): MailFetchResult {
        val position = session.examineAllMail()
        val newest = position.uidNext - 1
        // All Mail was rebuilt: its old UIDs mean nothing. Start again from now.
        if (position.uidValidity != uidValidity) {
            return MailFetchResult(MailProblem.NONE, position.uidValidity, newest, emptyList())
        }
        if (newest <= lastUid) return MailFetchResult(MailProblem.NONE, uidValidity, lastUid, emptyList())
        val found = session.searchFrom(lastUid, BankSenders.domains + ShowSenders.domains)
        val batch = found.take(MAX_PER_CHECK)
        val messages = session.outlines(batch).mapNotNull { outline -> message(session, outline) }
        // More than one check's worth: carry on from the last one read next time.
        val next = if (found.size > batch.size) batch.last() else maxOf(newest, found.lastOrNull() ?: lastUid)
        return MailFetchResult(MailProblem.NONE, uidValidity, next, messages)
    }

    private fun message(session: GmailImap.Session, outline: MailOutline): MailMessage? {
        val isShow = ShowSenders.isShow(outline.from)
        if (!isShow && !BankSenders.isBank(outline.from)) return null
        val part = (if (isShow) outline.html else outline.part) ?: return null
        val bytes = session.part(outline.uid, part.section) ?: return null
        val text = if (isShow) {
            MailText.source(bytes, part.encoding, part.charset).take(MAX_HTML)
        } else {
            MailText.decode(bytes, part.encoding, part.charset, part.html).take(MAX_TEXT)
        }
        if (text.isBlank()) return null
        return MailMessage(outline.uid, BankSenders.nameOf(outline.from), text, isShow, outline.receivedAt)
    }

    override fun hasPassword(address: String): Boolean = passwords.has(address)

    override fun forget(address: String) = passwords.forget(address)

    override fun picture(url: String): ByteArray? = pictures.fetch(url)

    override fun moviePage(): String? = pictures.moviePage()

    companion object {
        /** Emails read in one check; the rest wait for the next. */
        const val MAX_PER_CHECK = 50

        /** Characters of an email's text sent to Dart. The payment comes first. */
        const val MAX_TEXT = 8_000

        /** Characters of a booking email's HTML; the real ones have about 40,000. */
        const val MAX_HTML = 200_000

        fun problemOf(error: Throwable): MailProblem = when (error) {
            is LoginRefused -> if (NOT_ALLOWED.containsMatchIn(error.text)) {
                MailProblem.NOT_ALLOWED
            } else {
                MailProblem.WRONG_PASSWORD
            }
            is UnknownHostException, is NoRouteToHostException, is SocketTimeoutException, is SocketException ->
                MailProblem.OFFLINE
            is GeneralSecurityException, is IOException -> MailProblem.FAILED
            else -> MailProblem.FAILED
        }

        /** Gmail's words when the account may not sign in with an app password at all. */
        private val NOT_ALLOWED = Regex("web ?browser|WEBALERT|not enabled|disabled|not allowed", RegexOption.IGNORE_CASE)
    }
}
