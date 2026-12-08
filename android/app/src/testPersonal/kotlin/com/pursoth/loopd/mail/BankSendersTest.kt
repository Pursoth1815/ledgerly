package com.pursoth.loopd.mail

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BankSendersTest {
    @Test
    fun banksAreKnownByTheirDomain() {
        assertTrue(BankSenders.isBank("YES BANK Alerts <alerts@yes.bank.in>"))
        assertTrue(BankSenders.isBank("credit_cards@icicibank.com"))
        assertTrue(BankSenders.isBank("\"HDFC\" <alerts@hdfcbank.net>"))
        assertFalse(BankSenders.isBank("Friend <friend@example.com>"))
        assertFalse(BankSenders.isBank("Fake <alerts@notbank.in>"))
        assertFalse(BankSenders.isBank("Fake <alerts@yes.bank.in.example.com>"))
    }

    @Test
    fun theNameOrTheAddressIsTheSender() {
        assertEquals("YES BANK Alerts", BankSenders.nameOf("\"YES BANK Alerts\" <alerts@yes.bank.in>"))
        assertEquals("alerts@yes.bank.in", BankSenders.nameOf("<ALERTS@yes.bank.in>"))
    }
}
