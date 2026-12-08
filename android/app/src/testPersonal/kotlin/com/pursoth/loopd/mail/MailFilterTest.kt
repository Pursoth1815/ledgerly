package com.pursoth.loopd.mail

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Made-up texts and addresses only (CLAUDE.md, privacy of test data). */
class MailFilterTest {
    private val saved = setOf("asha.k@example.com", "asha.work@example.com")
    private val payment = "INR 249.00 spent on your YES BANK Credit Card ending 4417 at ZEPTO on 08-12-2026 13:31."

    @Test
    fun onlyMailAppsAreLookedAt() {
        assertTrue(MailFilter.isMail("com.google.android.gm", null))
        assertTrue(MailFilter.isMail("com.example.somemail", "email"))
        assertFalse(MailFilter.isMail("com.whatsapp", "msg"))
        assertFalse(MailFilter.isMail("com.example.bank", null))
    }

    @Test
    fun theReceivingAddressComesFromTheSubTextOnly() {
        assertEquals("asha.k@example.com", MailFilter.receivingAddress("Asha.K@Example.com", null))
        assertEquals("asha.k@example.com", MailFilter.receivingAddress(null, "asha.k@example.com"))
        assertNull(MailFilter.receivingAddress("Inbox", null))
        assertNull(MailFilter.receivingAddress(null, null))
    }

    @Test
    fun theExpandedTextIsTheEmail() {
        assertEquals("whole email", MailFilter.textOf("whole email", "first line", null))
        assertEquals("a\nb", MailFilter.textOf(null, "first line", listOf("a", "b")))
        assertEquals("first line", MailFilter.textOf("  ", "first line", null))
        assertNull(MailFilter.textOf(null, null, null))
    }

    @Test
    fun aPaymentNamesAnAmount() {
        assertTrue(MailFilter.mayBePayment(payment))
        assertTrue(MailFilter.mayBePayment("Rs.80 debited via UPI"))
        assertTrue(MailFilter.mayBePayment("₹ 1,499 sent"))
        assertFalse(MailFilter.mayBePayment("Your statement for November is ready"))
    }

    @Test
    fun onlyBankEmailsToASavedAddressArePassedOn() {
        fun wanted(
            pkg: String = "com.google.android.gm",
            summary: Boolean = false,
            address: String? = "asha.k@example.com",
            text: String? = payment,
        ) = MailFilter.wanted(pkg, null, summary, address, text, saved)

        assertTrue(wanted())
        // Gmail's summary copy of a group repeats the same text.
        assertFalse(wanted(summary = true))
        assertFalse(wanted(address = "someone@example.com"))
        assertFalse(wanted(address = null))
        assertFalse(wanted(text = "Lunch at 1?"))
        assertFalse(wanted(text = null))
        assertFalse(wanted(pkg = "com.whatsapp"))
    }
}
