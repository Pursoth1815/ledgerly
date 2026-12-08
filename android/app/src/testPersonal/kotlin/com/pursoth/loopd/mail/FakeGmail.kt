package com.pursoth.loopd.mail

import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.ServerSocket
import java.net.Socket
import java.util.Collections
import kotlin.concurrent.thread

/**
 * A pretend Gmail IMAP server on this machine, with made-up emails. It
 * answers the commands Loopd sends and records them, so tests can check that
 * nothing but read-only commands is sent.
 */
class FakeGmail(
    var password: String = "abcdefghijklmnop",
    var uidValidity: Long = 7,
    var loginRefusal: String = "[AUTHENTICATIONFAILED] Invalid credentials (Failure)",
) : AutoCloseable {
    class Mail(val uid: Long, val from: String, val body: String, val html: Boolean = false)

    val mails = mutableListOf<Mail>()
    val commands: MutableList<String> = Collections.synchronizedList(mutableListOf())
    var uidNext: Long = 100

    private val server = ServerSocket(0)

    init {
        thread(isDaemon = true) {
            while (!server.isClosed) {
                val socket = runCatching { server.accept() }.getOrNull() ?: break
                thread(isDaemon = true) { serve(socket) }
            }
        }
    }

    fun open(): ImapTransport {
        val socket = Socket("127.0.0.1", server.localPort)
        return ImapTransport(socket.getInputStream(), socket.getOutputStream(), socket)
    }

    private fun serve(socket: Socket) = socket.use {
        val input = BufferedReader(InputStreamReader(socket.getInputStream(), Charsets.UTF_8))
        val out = socket.getOutputStream()
        fun send(text: String) {
            out.write(text.toByteArray(Charsets.UTF_8))
            out.flush()
        }
        send("* OK Gimap ready\r\n")
        while (true) {
            val line = input.readLine() ?: break
            commands += line.replace(Regex("LOGIN (\"[^\"]*\") \"[^\"]*\""), "LOGIN $1 \"…\"")
            val tag = line.substringBefore(' ')
            val command = line.substringAfter(' ')
            send(answer(tag, command))
            if (command == "LOGOUT") break
        }
    }

    private fun answer(tag: String, command: String): String = when {
        command.startsWith("LOGIN") ->
            if (command.endsWith("\"$password\"")) "$tag OK signed in\r\n" else "$tag NO $loginRefusal\r\n"
        command.startsWith("LIST") ->
            "* LIST (\\HasNoChildren) \"/\" \"INBOX\"\r\n" +
                "* LIST (\\All \\HasNoChildren) \"/\" \"[Gmail]/All Mail\"\r\n$tag OK done\r\n"
        command.startsWith("EXAMINE") ->
            "* OK [UIDVALIDITY $uidValidity] valid\r\n* OK [UIDNEXT $uidNext] next\r\n$tag OK [READ-ONLY] examined\r\n"
        command.startsWith("UID SEARCH") -> {
            val from = Regex("UID (\\d+):\\*").find(command)!!.groupValues[1].toLong()
            val domains = Regex("FROM \"([^\"]+)\"").findAll(command).map { it.groupValues[1] }.toList()
            val found = mails.filter { mail -> mail.uid >= from && domains.any { mail.from.contains(it) } }
            "* SEARCH ${found.joinToString(" ") { it.uid.toString() }}".trimEnd() + "\r\n$tag OK done\r\n"
        }
        command.startsWith("UID FETCH") && command.contains("BODYSTRUCTURE") -> {
            val uids = command.removePrefix("UID FETCH ").substringBefore(' ').split(',').map { it.toLong() }
            mails.filter { it.uid in uids }.joinToString("") { mail ->
                val header = "From: ${mail.from}\r\n\r\n"
                val subtype = if (mail.html) "HTML" else "PLAIN"
                "* ${mail.uid} FETCH (UID ${mail.uid} INTERNALDATE \"07-Dec-2026 13:13:00 +0530\" " +
                    "BODYSTRUCTURE (\"TEXT\" \"$subtype\" (\"CHARSET\" \"UTF-8\") NIL NIL \"7BIT\" ${mail.body.length} 3) " +
                    "BODY[HEADER.FIELDS (FROM)] {${header.length}}\r\n$header)\r\n"
            } + "$tag OK done\r\n"
        }
        command.startsWith("UID FETCH") -> {
            val uid = command.removePrefix("UID FETCH ").substringBefore(' ').toLong()
            val mail = mails.single { it.uid == uid }
            val bytes = mail.body.toByteArray(Charsets.UTF_8)
            "* 1 FETCH (UID $uid BODY[1] {${bytes.size}}\r\n${mail.body})\r\n$tag OK done\r\n"
        }
        command == "LOGOUT" -> "* BYE bye\r\n$tag OK bye\r\n"
        else -> "$tag BAD unknown\r\n"
    }

    override fun close() = server.close()
}
