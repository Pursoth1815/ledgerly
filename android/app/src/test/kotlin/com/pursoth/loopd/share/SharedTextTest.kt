package com.pursoth.loopd.share

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** Shared text is given once, and only text is kept. */
class SharedTextTest {
    @Before
    fun empty() {
        SharedText.take()
    }

    @Test
    fun isGivenOnce() {
        assertTrue(SharedText.keep("Rs 10 paid"))
        assertEquals(SharedText.Kept("Rs 10 paid", selected = false), SharedText.take())
        assertNull(SharedText.take())
    }

    @Test
    fun theLastOneWins() {
        SharedText.keep("first")
        SharedText.keep("second")
        assertEquals("second", SharedText.take()?.text)
    }

    @Test
    fun nothingIsNotKept() {
        SharedText.keep("first")
        assertFalse(SharedText.keep(null))
        assertFalse(SharedText.keep("  \n"))
        assertEquals("first", SharedText.take()?.text)
    }

    @Test
    fun selectedTextSaysSo() {
        SharedText.keep("Buy bulbs", selected = true)
        assertEquals(SharedText.Kept("Buy bulbs", selected = true), SharedText.take())
    }

    @Test
    fun longTextIsCut() {
        SharedText.keep("x".repeat(SharedText.MAX_LENGTH + 1))
        assertEquals(SharedText.MAX_LENGTH, SharedText.take()!!.text.length)
    }
}
