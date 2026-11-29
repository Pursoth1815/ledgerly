package com.pursoth.loopd.bridge

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Messages from phone numbers never reach Dart (proposal section 5). */
class SmsApiImplTest {
    @Test
    fun businessSendersHaveLetters() {
        assertTrue(SmsApiImpl.isBusiness("AD-HDFCBK-S"))
        assertTrue(SmsApiImpl.isBusiness("YESBNK"))
    }

    @Test
    fun phoneNumbersAreSkipped() {
        assertFalse(SmsApiImpl.isBusiness("+919876500000"))
        assertFalse(SmsApiImpl.isBusiness("9876500000"))
        assertFalse(SmsApiImpl.isBusiness(null))
    }
}
