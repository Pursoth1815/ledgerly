package com.pursoth.loopd.mail

import org.junit.Assert.assertEquals
import org.junit.Test

/** Made-up text only. */
class MailTextTest {
    @Test
    fun quotedPrintableJoinsSoftBreaksAndDecodesBytes() {
        val text = "INR 185.00 spent at LAKE =\r\nMESS =E2=82=B9 ok".toByteArray()
        assertEquals("INR 185.00 spent at LAKE MESS ₹ ok", MailText.decode(text, "quoted-printable", "utf-8", html = false))
    }

    @Test
    fun base64IsDecodedWithItsCharset() {
        val encoded = java.util.Base64.getMimeEncoder().encode("Rs.640.00 is debited".toByteArray())
        assertEquals("Rs.640.00 is debited", MailText.decode(encoded, "BASE64", "us-ascii", html = false))
    }

    @Test
    fun htmlBecomesTheTextAPersonReads() {
        val html = """
            <html><head><style>p{color:red}</style></head><body>
            <p>Dear Customer,</p><table><tr><td>Rs.&nbsp;263.00</td><td>debited</td></tr></table>
            <div>towards LAKE&amp;CO<br>on 28 Nov, 2026</div><!-- hidden --></body></html>
        """.trimIndent()
        assertEquals(
            "Dear Customer,\nRs. 263.00 debited\ntowards LAKE&CO\non 28 Nov, 2026",
            MailText.decode(html.toByteArray(), "7bit", null, html = true),
        )
    }

    @Test
    fun encodedWordsInAHeaderAreDecoded() {
        assertEquals("YES BANK Alerts <alerts@example.bank.in>", MailText.header("=?UTF-8?B?WUVTIEJBTksgQWxlcnRz?= <alerts@example.bank.in>"))
        assertEquals("Lake Bank_ ok", MailText.header("=?utf-8?Q?Lake_Bank=5F?= ok"))
    }

    @Test
    fun anUnknownCharsetFallsBackToUtf8() {
        assertEquals("ok", MailText.decode("ok".toByteArray(), null, "x-made-up", html = false))
    }
}
