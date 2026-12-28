package com.pursoth.loopd.mail

import java.io.Closeable
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.InetSocketAddress
import java.net.Socket
import java.text.ParseException
import java.text.SimpleDateFormat
import java.util.Locale
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

/** A connection to the mail server: what to read, what to write, and how to close it. */
class ImapTransport(val input: InputStream, val output: OutputStream, private val closer: Closeable) : Closeable {
    override fun close() = closer.close()
}

/** Gmail said no to LOGIN; [text] is its reason. */
class LoginRefused(val text: String) : IOException("login refused")

/** Where All Mail stands: its UIDVALIDITY and the UID the next email will get. */
data class MailboxPosition(val uidValidity: Long, val uidNext: Long)

/** One email's outline: when it came, who sent it, and which parts hold its text and its HTML. */
data class MailOutline(
    val uid: Long,
    val receivedAt: Long,
    val from: String,
    val part: TextPart?,
    val html: TextPart?,
)

/**
 * The few IMAP commands Loopd sends to Gmail (ADR 0019): LOGIN, LIST to find
 * All Mail, EXAMINE (read-only), UID SEARCH, UID FETCH with BODY.PEEK (never
 * marks an email read) and LOGOUT. Nothing that changes the mailbox is ever
 * sent.
 */
class GmailImap(private val open: () -> ImapTransport = ::openTls) {
    fun <T> session(address: String, password: String, block: (Session) -> T): T {
        open().use { transport ->
            val session = Session(transport)
            session.greeting()
            val login = session.command("LOGIN ${quote(address)} ${quote(password)}")
            if (login.status != "OK") throw LoginRefused(login.text)
            try {
                return block(session)
            } finally {
                runCatching { session.command("LOGOUT") }
            }
        }
    }

    class Reply(val status: String, val text: String, val lines: List<ImapLine>)

    class Session(transport: ImapTransport) {
        private val reader = ImapReader(transport.input)
        private val output = transport.output
        private var count = 0

        fun greeting() {
            val line = reader.read()
            if (line !is StatusLine || line.kind !in setOf("OK", "PREAUTH")) throw ImapProtocolException("no greeting")
        }

        fun command(command: String): Reply {
            val tag = "L${++count}"
            output.write("$tag $command\r\n".toByteArray(Charsets.UTF_8))
            output.flush()
            val lines = mutableListOf<ImapLine>()
            while (true) {
                when (val line = reader.read()) {
                    is TaggedLine -> if (line.tag == tag) return Reply(line.status, line.text, lines)
                    is ContinuationLine -> throw ImapProtocolException("unexpected continuation")
                    is StatusLine -> if (line.kind == "BYE" && command != "LOGOUT") {
                        throw ImapProtocolException("server closed the connection")
                    } else {
                        lines += line
                    }
                    else -> lines += line
                }
            }
        }

        /** Opens All Mail read-only and says where it stands. */
        fun examineAllMail(): MailboxPosition {
            val name = allMailName()
            val reply = command("EXAMINE ${quote(name)}")
            if (reply.status != "OK") throw ImapProtocolException("EXAMINE refused")
            var validity: Long? = null
            var next: Long? = null
            for (line in reply.lines) {
                if (line !is StatusLine) continue
                Regex("\\[UIDVALIDITY (\\d+)]").find(line.text)?.let { validity = it.groupValues[1].toLong() }
                Regex("\\[UIDNEXT (\\d+)]").find(line.text)?.let { next = it.groupValues[1].toLong() }
            }
            return MailboxPosition(
                validity ?: throw ImapProtocolException("no UIDVALIDITY"),
                next ?: throw ImapProtocolException("no UIDNEXT"),
            )
        }

        /** Gmail's All Mail by its `\All` flag, as its name depends on the language. */
        private fun allMailName(): String {
            val reply = command("LIST \"\" \"*\"")
            for (line in reply.lines) {
                val tokens = (line as? DataLine)?.tokens ?: continue
                if (tokens.size < 4 || (tokens[0] as? String)?.uppercase() != "LIST") continue
                val flags = (tokens[1] as? List<*>)?.mapNotNull { (it as? String)?.lowercase() } ?: continue
                if ("\\all" in flags) return imapText(tokens[3]) ?: continue
            }
            return "INBOX"
        }

        /** UIDs after [afterUid] of emails from any of [senders], lowest first. */
        fun searchFrom(afterUid: Long, senders: List<String>): List<Long> {
            val reply = command("UID SEARCH UID ${afterUid + 1}:* ${fromAny(senders)}")
            if (reply.status != "OK") throw ImapProtocolException("SEARCH refused")
            return reply.lines
                .filterIsInstance<DataLine>()
                .filter { (it.tokens.firstOrNull() as? String)?.uppercase() == "SEARCH" }
                .flatMap { line -> line.tokens.drop(1).mapNotNull { (it as? String)?.toLongOrNull() } }
                .filter { it > afterUid }
                .distinct()
                .sorted()
        }

        /** When each email came, its From header and its text part. */
        fun outlines(uids: List<Long>): List<MailOutline> {
            if (uids.isEmpty()) return emptyList()
            val reply = command(
                "UID FETCH ${uids.joinToString(",")} (UID INTERNALDATE BODYSTRUCTURE BODY.PEEK[HEADER.FIELDS (FROM)])",
            )
            if (reply.status != "OK") throw ImapProtocolException("FETCH refused")
            return reply.lines.mapNotNull { line -> fetched(line)?.let(::outline) }.sortedBy { it.uid }
        }

        /** The bytes of one part of the email [uid], read without marking it read. */
        fun part(uid: Long, section: String): ByteArray? {
            val reply = command("UID FETCH $uid (BODY.PEEK[$section])")
            if (reply.status != "OK") throw ImapProtocolException("FETCH refused")
            for (line in reply.lines) {
                val items = fetched(line) ?: continue
                val value = items.entries.firstOrNull { it.key.startsWith("BODY[") }?.value
                return when (value) {
                    is ByteArray -> value
                    is String -> value.toByteArray(Charsets.UTF_8)
                    else -> null
                }
            }
            return null
        }

        private fun outline(items: Map<String, Any?>): MailOutline? {
            val uid = (items["UID"] as? String)?.toLongOrNull() ?: return null
            val received = parseInternalDate(imapText(items["INTERNALDATE"])) ?: return null
            val header = items.entries.firstOrNull { it.key.startsWith("BODY[HEADER") }?.value
            val from = MailText.header(imapText(header).orEmpty().substringAfter(':', ""))
            val structure = items["BODYSTRUCTURE"] as? List<*>
            return MailOutline(
                uid,
                received,
                from,
                structure?.let(BodyStructure::textPart),
                structure?.let(BodyStructure::htmlPart),
            )
        }

        /** A `* n FETCH (…)` line as its items, keyed in upper case. */
        private fun fetched(line: ImapLine): Map<String, Any?>? {
            val tokens = (line as? DataLine)?.tokens ?: return null
            if (tokens.size < 3 || (tokens[1] as? String)?.uppercase() != "FETCH") return null
            val list = tokens[2] as? List<*> ?: return null
            val items = mutableMapOf<String, Any?>()
            var i = 0
            while (i + 1 < list.size) {
                val key = (list[i] as? String)?.uppercase() ?: break
                items[key] = list[i + 1]
                i += 2
            }
            return items
        }
    }

    companion object {
        const val HOST = "imap.gmail.com"
        const val PORT = 993
        private const val CONNECT_TIMEOUT_MS = 10_000
        private const val READ_TIMEOUT_MS = 20_000

        /** TLS to Gmail only, with the host name checked against its certificate. */
        fun openTls(): ImapTransport {
            val plain = Socket()
            try {
                plain.connect(InetSocketAddress(HOST, PORT), CONNECT_TIMEOUT_MS)
                plain.soTimeout = READ_TIMEOUT_MS
                val factory = SSLSocketFactory.getDefault() as SSLSocketFactory
                val tls = factory.createSocket(plain, HOST, PORT, true) as SSLSocket
                tls.sslParameters = tls.sslParameters.apply { endpointIdentificationAlgorithm = "HTTPS" }
                tls.startHandshake()
                return ImapTransport(tls.inputStream, tls.outputStream, tls)
            } catch (error: IOException) {
                runCatching { plain.close() }
                throw error
            }
        }

        fun quote(text: String): String = "\"" + text.replace("\\", "\\\\").replace("\"", "\\\"") + "\""

        /** `OR FROM "a" OR FROM "b" FROM "c"`: from any of [senders]. */
        fun fromAny(senders: List<String>): String {
            require(senders.isNotEmpty())
            val terms = senders.map { "FROM ${quote(it)}" }
            return terms.dropLast(1).joinToString("") { "OR $it " } + terms.last()
        }

        fun parseInternalDate(text: String?): Long? {
            if (text == null) return null
            return try {
                SimpleDateFormat("d-MMM-yyyy HH:mm:ss Z", Locale.US).parse(text.trim())?.time
            } catch (_: ParseException) {
                null
            }
        }
    }
}
