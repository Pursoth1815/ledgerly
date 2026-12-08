package com.pursoth.loopd.mail

import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.EOFException
import java.io.IOException
import java.io.InputStream

/** One line of a server's answer, with any literals it carried (RFC 3501). */
sealed interface ImapLine

/** The answer that ends a command: `L1 OK …`, `L1 NO …` or `L1 BAD …`. */
data class TaggedLine(val tag: String, val status: String, val text: String) : ImapLine

/** `* OK […] …`, `* NO …`, `* BYE …`: a status with free text. */
data class StatusLine(val kind: String, val text: String) : ImapLine

/**
 * Any other `*` line as tokens: a [String] for an atom, number or quoted
 * string, a [ByteArray] for a literal, a [List] for a parenthesised list, and
 * null for NIL. An atom such as `BODY[HEADER.FIELDS (FROM)]` stays one token.
 */
data class DataLine(val tokens: List<Any?>) : ImapLine

/** `+ …`: the server waits for more. Loopd never sends anything that asks for it. */
data object ContinuationLine : ImapLine

class ImapProtocolException(message: String) : IOException(message)

/** Reads a server's answers one line at a time, literals included. */
class ImapReader(input: InputStream) {
    private val input = BufferedInputStream(input)

    fun read(): ImapLine {
        if (peek() == '+'.code) {
            restOfLine()
            return ContinuationLine
        }
        val tag = word()
        space()
        if (tag != "*") return TaggedLine(tag, word().uppercase(), restOfLine())
        val first = word()
        if (first.uppercase() in STATUS) return StatusLine(first.uppercase(), restOfLine())
        val tokens = mutableListOf<Any?>(first)
        tokens.addAll(untilEndOfLine())
        return DataLine(tokens)
    }

    private fun untilEndOfLine(): List<Any?> {
        val tokens = mutableListOf<Any?>()
        while (true) {
            skipSpaces()
            if (peek() == CR) {
                endOfLine()
                return tokens
            }
            tokens.add(token())
        }
    }

    private fun token(): Any? = when (peek()) {
        '('.code -> list()
        '"'.code -> quoted()
        '{'.code -> literal()
        else -> atom().let { if (it.equals("NIL", ignoreCase = true)) null else it }
    }

    private fun list(): List<Any?> {
        next() // (
        val items = mutableListOf<Any?>()
        while (true) {
            skipSpaces()
            if (peek() == ')'.code) {
                next()
                return items
            }
            if (peek() == CR) throw ImapProtocolException("unclosed list")
            items.add(token())
        }
    }

    private fun quoted(): String {
        next() // "
        val bytes = ByteArrayOutputStream()
        while (true) {
            when (val c = next()) {
                '"'.code -> return bytes.toString(Charsets.UTF_8.name())
                '\\'.code -> bytes.write(next())
                CR, LF -> throw ImapProtocolException("line break in a quoted string")
                else -> bytes.write(c)
            }
        }
    }

    private fun literal(): ByteArray {
        next() // {
        val size = StringBuilder()
        while (true) {
            val c = next()
            if (c == '}'.code) break
            if (c !in '0'.code..'9'.code) throw ImapProtocolException("bad literal size")
            size.append(c.toChar())
        }
        endOfLine()
        val length = size.toString().toIntOrNull() ?: throw ImapProtocolException("bad literal size")
        if (length > MAX_LITERAL) throw ImapProtocolException("literal too large")
        val bytes = ByteArray(length)
        var read = 0
        while (read < length) {
            val n = input.read(bytes, read, length - read)
            if (n < 0) throw EOFException()
            read += n
        }
        return bytes
    }

    /** An atom; text in square brackets, spaces and parentheses too, belongs to it. */
    private fun atom(): String {
        val text = StringBuilder()
        while (true) {
            val c = peek()
            if (c == ' '.code || c == '('.code || c == ')'.code || c == CR) break
            next()
            text.append(c.toChar())
            if (c == '['.code) {
                var depth = 1
                while (depth > 0) {
                    val inner = next()
                    if (inner == CR || inner == LF) throw ImapProtocolException("unclosed [")
                    if (inner == '['.code) depth++
                    if (inner == ']'.code) depth--
                    text.append(inner.toChar())
                }
            }
        }
        if (text.isEmpty()) throw ImapProtocolException("empty atom")
        return text.toString()
    }

    private fun word(): String {
        val text = StringBuilder()
        while (peek() != ' '.code && peek() != CR) text.append(next().toChar())
        return text.toString()
    }

    private fun restOfLine(): String {
        val bytes = ByteArrayOutputStream()
        while (peek() != CR) bytes.write(next())
        endOfLine()
        return bytes.toString(Charsets.UTF_8.name()).trim()
    }

    private fun space() {
        if (peek() == ' '.code) next()
    }

    private fun skipSpaces() {
        while (peek() == ' '.code) next()
    }

    private fun endOfLine() {
        if (next() != CR || next() != LF) throw ImapProtocolException("expected a line break")
    }

    private fun peek(): Int {
        input.mark(1)
        val c = input.read()
        input.reset()
        if (c < 0) throw EOFException()
        return c
    }

    private fun next(): Int {
        val c = input.read()
        if (c < 0) throw EOFException()
        return c
    }

    private companion object {
        const val CR = 13
        const val LF = 10
        val STATUS = setOf("OK", "NO", "BAD", "BYE", "PREAUTH")

        /** An alert email is a few kilobytes; anything far larger is not one. */
        const val MAX_LITERAL = 2 * 1024 * 1024
    }
}

/** A token as text: a literal's bytes are read as UTF-8. */
fun imapText(token: Any?): String? = when (token) {
    is String -> token
    is ByteArray -> String(token, Charsets.UTF_8)
    else -> null
}
