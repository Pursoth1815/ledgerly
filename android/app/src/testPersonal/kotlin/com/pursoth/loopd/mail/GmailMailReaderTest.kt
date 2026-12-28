package com.pursoth.loopd.mail

import com.pursoth.loopd.bridge.MailProblem
import com.pursoth.loopd.security.FakeKeyWrapper
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** Made-up addresses, shops and digits only. */
class GmailMailReaderTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val gmail = FakeGmail()
    private val address = "asha.k@example.com"
    private val card = "INR 185.00 spent on YES BANK Card X4417 @UPI_LAKE MESS 07-12-2026 01:12:45 pm."

    private fun reader(): GmailMailReader =
        GmailMailReader(MailPasswords(FakeKeyWrapper(), folder.root), GmailImap { gmail.open() })

    @After
    fun stop() = gmail.close()

    @Test
    fun connectKeepsThePasswordAndStartsAfterTheNewestEmail() {
        val reader = reader()
        val result = reader.connect(address, "abcd efgh ijkl mnop")
        assertEquals(MailProblem.NONE, result.problem)
        assertEquals(7L, result.uidValidity)
        assertEquals(100L, result.uidNext)
        assertTrue(reader.hasPassword(address))
        assertTrue(gmail.commands.any { it.contains("EXAMINE \"[Gmail]/All Mail\"") })
    }

    @Test
    fun aWrongPasswordIsSaidSoAndNotKept() {
        val reader = reader()
        assertEquals(MailProblem.WRONG_PASSWORD, reader.connect(address, "wrong").problem)
        assertFalse(reader.hasPassword(address))
    }

    @Test
    fun gmailRefusingAppPasswordsIsNotAllowed() {
        gmail.loginRefusal = "[ALERT] Please log in via your web browser"
        assertEquals(MailProblem.NOT_ALLOWED, reader().connect(address, "wrong").problem)
    }

    @Test
    fun fetchReadsOnlyNewBankEmailsAndMovesOn() {
        val reader = reader()
        reader.connect(address, "abcdefghijklmnop")
        gmail.mails += FakeGmail.Mail(99, "YES BANK Alerts <alerts@yes.bank.in>", "old $card")
        gmail.mails += FakeGmail.Mail(100, "YES BANK Alerts <alerts@yes.bank.in>", card)
        gmail.mails += FakeGmail.Mail(101, "A friend <friend@example.com>", "lunch?")
        gmail.mails += FakeGmail.Mail(102, "\"Lake Bank\" <alerts@lakebank.bank.in>", "<p>Rs.640.00 is debited</p>", html = true)
        gmail.uidNext = 103

        val result = reader.fetch(address, 7, 99)
        assertEquals(MailProblem.NONE, result.problem)
        assertEquals(listOf(100L, 102L), result.messages.map { it.uid })
        assertEquals(card, result.messages[0].text)
        assertEquals("YES BANK Alerts", result.messages[0].sender)
        assertFalse(result.messages[0].isShow)
        assertEquals("Rs.640.00 is debited", result.messages[1].text)
        assertEquals(102L, result.lastUid)
        assertEquals(1796629380000L, result.messages[0].receivedAt)

        val again = reader.fetch(address, 7, result.lastUid)
        assertTrue(again.messages.isEmpty())
        assertEquals(102L, again.lastUid)
    }

    @Test
    fun aBookingEmailComesWithItsHtml() {
        val reader = reader()
        reader.connect(address, "abcdefghijklmnop")
        val html = "<p itemprop=\"name\">Moonlit Harbour</p>"
        gmail.mails += FakeGmail.Mail(100, "BookMyShow <tickets@bookmyshow.email>", html, html = true)
        gmail.mails += FakeGmail.Mail(101, "BookMyShow <tickets@bookmyshow.com.example.com>", html, html = true)
        gmail.mails += FakeGmail.Mail(102, "BookMyShow <tickets@bookmyshow.com>", "no HTML part")
        gmail.mails += FakeGmail.Mail(103, "District <tickets@district.in>", html, html = true)
        gmail.uidNext = 104

        val result = reader.fetch(address, 7, 99)
        assertEquals(listOf(100L, 103L), result.messages.map { it.uid })
        assertTrue(result.messages.all { it.isShow && it.text == html })
        assertEquals(103L, result.lastUid)
    }

    @Test
    fun onlyReadOnlyCommandsAreSent() {
        val reader = reader()
        reader.connect(address, "abcdefghijklmnop")
        gmail.mails += FakeGmail.Mail(100, "alerts@yes.bank.in", card)
        gmail.uidNext = 101
        reader.fetch(address, 7, 99)
        val verbs = gmail.commands.map { it.substringAfter(' ').substringBefore(' ') }.toSet()
        assertEquals(setOf("LOGIN", "LIST", "EXAMINE", "UID", "LOGOUT"), verbs)
        assertTrue(gmail.commands.filter { it.contains("UID FETCH") }.all { "BODY.PEEK" in it })
        assertFalse(gmail.commands.any { it.contains("STORE") || it.contains("SELECT") || it.contains("EXPUNGE") })
    }

    @Test
    fun aRebuiltMailboxStartsAgainFromNow() {
        val reader = reader()
        reader.connect(address, "abcdefghijklmnop")
        gmail.uidValidity = 8
        gmail.uidNext = 40
        gmail.mails += FakeGmail.Mail(30, "alerts@yes.bank.in", card)
        val result = reader.fetch(address, 7, 99)
        assertTrue(result.messages.isEmpty())
        assertEquals(8L, result.uidValidity)
        assertEquals(39L, result.lastUid)
    }

    @Test
    fun noPasswordKeptAndAPasswordThatStoppedWorking() {
        assertEquals(MailProblem.NO_PASSWORD, reader().fetch(address, 7, 99).problem)
        val reader = reader()
        reader.connect(address, "abcdefghijklmnop")
        gmail.password = "changed"
        assertEquals(MailProblem.WRONG_PASSWORD, reader.fetch(address, 7, 99).problem)
    }

    @Test
    fun noServerIsOffline() {
        val reader = GmailMailReader(MailPasswords(FakeKeyWrapper(), folder.root), GmailImap { throw java.net.UnknownHostException() })
        assertEquals(MailProblem.OFFLINE, reader.connect(address, "x").problem)
    }

    @Test
    fun forgetDropsThePassword() {
        val reader = reader()
        reader.connect(address, "abcdefghijklmnop")
        reader.forget(address)
        assertFalse(reader.hasPassword(address))
    }
}
