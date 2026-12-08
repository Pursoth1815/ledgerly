package com.pursoth.loopd.mail

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ImapReaderTest {
    private fun reader(text: String) = ImapReader(text.replace("\n", "\r\n").toByteArray().inputStream())

    @Test
    fun readsStatusTaggedAndDataLines() {
        val lines = reader(
            """
            * OK [UIDVALIDITY 7] UIDs valid
            * SEARCH 12 15
            * LIST (\HasNoChildren \All) "/" "[Gmail]/All Mail"
            L1 OK Success
            """.trimIndent() + "\n",
        )
        assertEquals(StatusLine("OK", "[UIDVALIDITY 7] UIDs valid"), lines.read())
        assertEquals(DataLine(listOf("SEARCH", "12", "15")), lines.read())
        assertEquals(DataLine(listOf("LIST", listOf("\\HasNoChildren", "\\All"), "/", "[Gmail]/All Mail")), lines.read())
        assertEquals(TaggedLine("L1", "OK", "Success"), lines.read())
    }

    @Test
    fun aSearchWithNothingFoundHasNoNumbers() {
        assertEquals(DataLine(listOf("SEARCH")), reader("* SEARCH\n").read())
    }

    @Test
    fun readsALiteralAndKeepsABracketedAtomWhole() {
        val body = "Line one\r\nLine (two)"
        val text = "* 3 FETCH (UID 101 BODY[HEADER.FIELDS (FROM)] {${body.length}}\r\n$body NIL)\r\n"
        val line = ImapReader(text.toByteArray().inputStream()).read() as DataLine
        assertEquals("3", line.tokens[0])
        assertEquals("FETCH", line.tokens[1])
        val items = line.tokens[2] as List<*>
        assertEquals("UID", items[0])
        assertEquals("BODY[HEADER.FIELDS (FROM)]", items[2])
        assertArrayEquals(body.toByteArray(), items[3] as ByteArray)
        assertNull(items[4])
    }

    @Test
    fun quotedStringsKeepTheirEscapes() {
        val line = reader("* LIST () \"/\" \"a \\\"b\\\" c\"\n").read() as DataLine
        assertEquals("a \"b\" c", line.tokens[3])
    }
}
