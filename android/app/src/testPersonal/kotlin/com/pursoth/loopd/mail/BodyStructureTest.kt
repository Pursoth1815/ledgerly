package com.pursoth.loopd.mail

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class BodyStructureTest {
    private fun leaf(type: String, subtype: String, encoding: String, charset: String = "UTF-8") =
        listOf(type, subtype, listOf("CHARSET", charset), null, null, encoding, "131", "4")

    @Test
    fun aSinglePartEmailIsPartOne() {
        assertEquals(TextPart("1", html = false, encoding = "7BIT", charset = "UTF-8"), BodyStructure.textPart(leaf("TEXT", "PLAIN", "7BIT")))
    }

    @Test
    fun plainTextWinsOverHtml() {
        val alternative = listOf(leaf("TEXT", "PLAIN", "QUOTED-PRINTABLE"), leaf("TEXT", "HTML", "BASE64"), "ALTERNATIVE")
        assertEquals("1", BodyStructure.textPart(alternative)?.section)
    }

    @Test
    fun htmlInsideANestedMultipartIsFound() {
        val image = listOf("IMAGE", "PNG", listOf("NAME", "logo.png"), null, null, "BASE64", "900")
        val related = listOf(listOf(leaf("TEXT", "HTML", "BASE64", "ISO-8859-1"), image, "RELATED"), image, "MIXED")
        assertEquals(TextPart("1.1", html = true, encoding = "BASE64", charset = "ISO-8859-1"), BodyStructure.textPart(related))
    }

    @Test
    fun noTextPartIsNull() {
        assertNull(BodyStructure.textPart(listOf("IMAGE", "PNG", null, null, null, "BASE64", "900")))
    }
}
