package com.pursoth.loopd.mail

/** The part of an email that holds its text, and how it is encoded. */
data class TextPart(val section: String, val html: Boolean, val encoding: String?, val charset: String?)

/**
 * Picks an email's text from its BODYSTRUCTURE (RFC 3501): the plain-text
 * part, or else the HTML part. Gmail works out the structure, so Loopd never
 * downloads attachments or other parts. A forwarded email inside is skipped.
 */
object BodyStructure {
    fun textPart(structure: List<*>): TextPart? = parts(structure).let { all ->
        all.firstOrNull { !it.html } ?: all.firstOrNull()
    }

    /** The HTML part, for a booking email. */
    fun htmlPart(structure: List<*>): TextPart? = parts(structure).firstOrNull { it.html }

    private fun parts(structure: List<*>): List<TextPart> = mutableListOf<TextPart>().also { walk(structure, "", it) }

    private fun walk(node: List<*>, path: String, into: MutableList<TextPart>) {
        if (node.firstOrNull() is List<*>) {
            // multipart: its parts come first, then its subtype and the rest.
            node.takeWhile { it is List<*> }.forEachIndexed { index, child ->
                val section = if (path.isEmpty()) "${index + 1}" else "$path.${index + 1}"
                walk(child as List<*>, section, into)
            }
            return
        }
        val type = imapText(node.getOrNull(0))?.lowercase() ?: return
        val subtype = imapText(node.getOrNull(1))?.lowercase() ?: return
        if (type != "text" || subtype !in setOf("plain", "html")) return
        val params = node.getOrNull(2) as? List<*>
        val charset = params?.chunked(2)
            ?.firstOrNull { imapText(it.getOrNull(0))?.equals("charset", ignoreCase = true) == true }
            ?.let { imapText(it.getOrNull(1)) }
        into += TextPart(
            section = path.ifEmpty { "1" },
            html = subtype == "html",
            encoding = imapText(node.getOrNull(5)),
            charset = charset,
        )
    }
}
