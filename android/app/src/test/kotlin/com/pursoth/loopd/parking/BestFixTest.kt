package com.pursoth.loopd.parking

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class BestFixTest {
    private val fixes = BestFix<String>()

    @Test
    fun `stops at a good fix and keeps the best before it`() {
        assertFalse(fixes.offer("rough", 60f, 0))
        assertFalse(fixes.offer("rougher", 80f, 0))
        assertEquals("rough", fixes.best)
        assertTrue(fixes.offer("good", 8f, 0))
        assertEquals("good", fixes.best)
    }

    @Test
    fun `an old fix or one far too rough is never used`() {
        assertFalse(fixes.offer("before parking", 5f, 60_000))
        assertFalse(fixes.offer("another street", 900f, 0))
        assertNull(fixes.best)
    }
}
