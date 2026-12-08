package com.pursoth.loopd.spikes

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Made-up texts and addresses only (CLAUDE.md, privacy of test data). */
class MailNoticeTextTest {
    @Test
    fun onlyMailAppsAreLookedAt() {
        assertTrue(MailNoticeText.isMail("com.google.android.gm", null))
        assertTrue(MailNoticeText.isMail("com.example.somemail", "email"))
        assertFalse(MailNoticeText.isMail("com.whatsapp", "msg"))
        assertFalse(MailNoticeText.isMail("com.example.bank", null))
    }

    @Test
    fun amountsAreSpottedInTheWaysBanksWriteThem() {
        assertTrue(MailNoticeText.hasAmount("Rs.250.00 has been debited from account **1234"))
        assertTrue(MailNoticeText.hasAmount("INR 1,499 spent on your card"))
        assertTrue(MailNoticeText.hasAmount("₹ 80 sent via UPI"))
        assertFalse(MailNoticeText.hasAmount("Your statement is ready"))
    }

    @Test
    fun accountEndingsAreSpotted() {
        assertTrue(MailNoticeText.hasEnding("debited from account **1234 to VPA"))
        assertTrue(MailNoticeText.hasEnding("spent on YES BANK Card X4417"))
        assertTrue(MailNoticeText.hasEnding("Credit Card ending 4417"))
        assertTrue(MailNoticeText.hasEnding("A/c XX123 debited"))
        assertFalse(MailNoticeText.hasEnding("Order 12345678 has shipped"))
    }

    @Test
    fun paymentsAreToldApartFromOtherMail() {
        assertTrue(MailNoticeText.looksLikePayment("You have done a UPI txn\nRs.250.00 has been debited"))
        assertTrue(MailNoticeText.looksLikePayment("Transaction alert for your account XX1234"))
        assertFalse(MailNoticeText.looksLikePayment("Team lunch on Friday?"))
        assertFalse(MailNoticeText.looksLikePayment("Your OTP is 482913"))
    }

    @Test
    fun digitsAreHidden() {
        assertEquals("Rs.###.## debited from **####", MailNoticeText.maskDigits("Rs.250.00 debited from **1234"))
    }

    @Test
    fun addressesShowOnlyTheirEnds() {
        assertEquals("ra…ce@example.com", MailNoticeText.maskAddress("ravi.finance@Example.com"))
        assertEquals("a…@example.com", MailNoticeText.maskAddress("abc@example.com"))
        assertEquals("(not an address)", MailNoticeText.maskAddress("no address"))
    }

    @Test
    fun theAddressIsFoundInWhicheverPartHasIt() {
        val fields = linkedMapOf("title" to "Bank Alerts", "text" to "Rs.10 spent", "subText" to "ravi.finance@example.com")
        assertEquals("ra…ce@example.com (in subText)", MailNoticeText.findAddress(fields))
        assertNull(MailNoticeText.findAddress(mapOf("text" to "Rs.10 spent", "subText" to null)))
    }

    @Test
    fun aPersonsNameIsNeverLogged() {
        assertEquals("HDFC Bank InstaAlerts", MailNoticeText.senderLabel("HDFC Bank InstaAlerts"))
        assertEquals("(sender hidden: not a bank name)", MailNoticeText.senderLabel("Ravi Kumar"))
        assertEquals("(no sender)", MailNoticeText.senderLabel(null))
    }

    @Test
    fun partLengthsSkipEmptyParts() {
        assertEquals("title 5 · bigText 3", MailNoticeText.partLengths(linkedMapOf("title" to "Alert", "text" to "", "bigText" to "Rs1")))
        assertEquals("no text", MailNoticeText.partLengths(mapOf("text" to null)))
    }
}
