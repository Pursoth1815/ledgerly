package com.pursoth.loopd.mail

import java.io.ByteArrayOutputStream
import java.nio.charset.Charset
import java.util.Base64

/** An email part's text, turned from its transfer encoding and charset into plain text. */
object MailText {
    fun decode(bytes: ByteArray, encoding: String?, charset: String?, html: Boolean): String {
        val text = source(bytes, encoding, charset)
        return if (html) htmlToText(text) else tidy(text)
    }

    /** The part as it was written, HTML and all. */
    fun source(bytes: ByteArray, encoding: String?, charset: String?): String {
        val raw = when (encoding?.lowercase()) {
            "base64" -> runCatching { Base64.getMimeDecoder().decode(bytes) }.getOrDefault(ByteArray(0))
            "quoted-printable" -> quotedPrintable(bytes)
            else -> bytes
        }
        return String(raw, charsetOf(charset))
    }

    fun quotedPrintable(bytes: ByteArray): ByteArray {
        val out = ByteArrayOutputStream(bytes.size)
        var i = 0
        while (i < bytes.size) {
            val b = bytes[i].toInt()
            if (b == '='.code) {
                // A soft line break joins two lines.
                if (i + 1 < bytes.size && bytes[i + 1].toInt() == '\n'.code) {
                    i += 2
                    continue
                }
                if (i + 2 < bytes.size && bytes[i + 1].toInt() == '\r'.code && bytes[i + 2].toInt() == '\n'.code) {
                    i += 3
                    continue
                }
                val hex = if (i + 2 < bytes.size) hexValue(bytes[i + 1], bytes[i + 2]) else -1
                if (hex >= 0) {
                    out.write(hex)
                    i += 3
                    continue
                }
            }
            out.write(b)
            i++
        }
        return out.toByteArray()
    }

    /** The text a person would read: no styles, scripts or tags, and entities decoded. */
    fun htmlToText(html: String): String {
        var text = html
            .replace(Regex("(?is)<(style|script|head|title)\\b.*?</\\1\\s*>"), " ")
            .replace(Regex("(?is)<!--.*?-->"), " ")
            .replace(Regex("(?i)<br\\s*/?>"), "\n")
            .replace(Regex("(?i)</(p|div|tr|li|h[1-6]|table|ul|ol)\\s*>"), "\n")
            .replace(Regex("(?i)</t[dh]\\s*>"), " ")
            .replace(Regex("(?s)<[^>]*>"), " ")
        text = entities(text)
        return tidy(text)
    }

    /** A header such as From, with RFC 2047 encoded words decoded. */
    fun header(value: String): String {
        val unfolded = value.replace(Regex("\r?\n[ \t]+"), " ")
        val joined = unfolded.replace(Regex("\\?=\\s+=\\?"), "?==?")
        return Regex("=\\?([^?]+)\\?([bBqQ])\\?([^?]*)\\?=").replace(joined) { match ->
            val (charset, kind, data) = match.destructured
            val bytes = if (kind.equals("b", ignoreCase = true)) {
                runCatching { Base64.getDecoder().decode(data) }.getOrNull()
            } else {
                quotedPrintable(data.replace('_', ' ').toByteArray(Charsets.US_ASCII))
            }
            if (bytes == null) match.value else String(bytes, charsetOf(charset))
        }.trim()
    }

    private fun entities(text: String): String = Regex("&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);").replace(text) { match ->
        val name = match.groupValues[1]
        when {
            name.startsWith("#x") || name.startsWith("#X") ->
                name.substring(2).toIntOrNull(16)?.let { String(Character.toChars(it)) } ?: match.value
            name.startsWith("#") -> name.substring(1).toIntOrNull()?.let { String(Character.toChars(it)) } ?: match.value
            else -> NAMED[name.lowercase()] ?: match.value
        }
    }

    /** Spaces inside a line made one, blank lines dropped, ends trimmed. */
    private fun tidy(text: String): String = text
        .replace("\r\n", "\n")
        .replace(' ', ' ')
        .lines()
        .map { it.replace(Regex("[ \t]+"), " ").trim() }
        .filter { it.isNotEmpty() }
        .joinToString("\n")

    private fun charsetOf(name: String?): Charset =
        runCatching { if (name.isNullOrBlank()) Charsets.UTF_8 else Charset.forName(name.trim()) }
            .getOrDefault(Charsets.UTF_8)

    private fun hexValue(a: Byte, b: Byte): Int {
        val high = Character.digit(a.toInt(), 16)
        val low = Character.digit(b.toInt(), 16)
        return if (high < 0 || low < 0) -1 else high * 16 + low
    }

    private val NAMED = mapOf(
        "nbsp" to " ", "amp" to "&", "lt" to "<", "gt" to ">", "quot" to "\"", "apos" to "'",
        "rsquo" to "’", "lsquo" to "‘", "rdquo" to "”", "ldquo" to "“",
        "ndash" to "–", "mdash" to "—", "bull" to "•", "middot" to "·",
        "hellip" to "…", "copy" to "©", "reg" to "®",
    )
}
