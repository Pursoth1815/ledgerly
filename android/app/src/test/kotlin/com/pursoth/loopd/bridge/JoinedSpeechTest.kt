package com.pursoth.loopd.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class JoinedSpeechTest {
    @Test
    fun `words on both sides of a pause are one line`() {
        val speech = JoinedSpeech()
        assertTrue(speech.partial("spent"))
        assertTrue(speech.partial("spent 500"))
        assertFalse("nothing new", speech.partial("spent 500"))
        assertFalse(speech.settle(listOf("spent 500")))
        assertTrue(speech.partial("on petrol"))
        assertEquals("spent 500 on petrol", speech.text)
        assertTrue("the last words are corrected", speech.settle(listOf("on petrol yesterday")))
        assertEquals("spent 500 on petrol yesterday", speech.text)
    }

    @Test
    fun `a start that hears nothing more loses nothing`() {
        val speech = JoinedSpeech()
        speech.partial("lent 5000")
        speech.settle(emptyList())
        speech.settle(emptyList())
        assertEquals("lent 5000", speech.text)
        assertEquals("", JoinedSpeech().apply { settle(listOf("")) }.text)
    }

    @Test
    fun `each part may have been said another way`() {
        val speech = JoinedSpeech()
        speech.settle(listOf("lent 5000", "length 52"))
        speech.settle(listOf("to Arun"))
        assertEquals(listOf("lent 5000 to Arun", "length 52 to Arun"), speech.readings)
        assertEquals(emptyList<String>(), JoinedSpeech().readings)
    }
}
