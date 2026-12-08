package com.pursoth.loopd.spikes

/**
 * Phase 6 spike: what a mail app's notification says about a bank email
 * (proposal Phase 6, step 1). Plain Kotlin, so it runs in JVM unit tests.
 *
 * Privacy: the spike's log never keeps the text itself. It keeps only what
 * this file works out: whether an amount and an account ending are in the
 * text, how long each part is, a bank-like sender name, and the address the
 * mail went to with most of it hidden.
 */
object MailNoticeText {
    /** Mail apps whose notifications the spike looks at. Every other app is ignored. */
    val MAIL_APPS = mapOf(
        "com.google.android.gm" to "Gmail",
        "com.google.android.gm.lite" to "Gmail Go",
        "com.microsoft.office.outlook" to "Outlook",
        "com.samsung.android.email.provider" to "Samsung Email",
        "com.yahoo.mobile.client.android.mail" to "Yahoo Mail",
        "com.zoho.mail" to "Zoho Mail",
        "ch.protonmail.android" to "Proton Mail",
    )

    /** Android's own category for an email notification. */
    const val EMAIL_CATEGORY = "email"

    fun isMail(packageName: String, category: String?): Boolean =
        packageName in MAIL_APPS || category == EMAIL_CATEGORY

    fun appName(packageName: String): String = MAIL_APPS[packageName] ?: "other mail app"

    private val AMOUNT = Regex("""(?i)(?:rs\.?|inr|₹)\s*[0-9][0-9,]*(?:\.[0-9]{1,2})?""")

    // An account or card ending: XX1234, **1234, x4417, "ending 1234",
    // "A/c 1234", "Card 1234". Three or four digits, as banks write them.
    private val ENDING = Regex(
        """(?i)(?:[x*]+\s?\d{3,4}\b|ending(?:\s+with)?\s+\d{3,4}\b|a/c\s*(?:no\.?\s*)?[x*]*\d{3,4}\b|card\s+(?:no\.?\s*)?[x*]*\d{4}\b)""",
    )

    private val MONEY_WORDS = Regex(
        """(?i)\b(debited|credited|spent|withdrawn|upi|txn|transaction|a/c|payment|paid|purchase)\b""",
    )

    private val ADDRESS = Regex("""[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}""")

    private val BANK_WORDS = Regex("""(?i)\b(bank|alerts?|card|cards|upi|instaalerts?|credit|payments?)\b""")

    fun hasAmount(text: String): Boolean = AMOUNT.containsMatchIn(text)

    fun hasEnding(text: String): Boolean = ENDING.containsMatchIn(text)

    /** A mail that may be a payment: an amount, or money words with an account ending. */
    fun looksLikePayment(text: String): Boolean =
        hasAmount(text) || (MONEY_WORDS.containsMatchIn(text) && hasEnding(text))

    /** Every digit becomes #, so the text keeps its shape but no numbers. */
    fun maskDigits(text: String): String = text.replace(Regex("""\d"""), "#")

    /**
     * An address with most of it hidden: "pu…ce@gmail.com". Enough to tell
     * the owner's own addresses apart on the phone, and nothing more.
     */
    fun maskAddress(address: String): String {
        val at = address.lastIndexOf('@')
        if (at <= 0) return "(not an address)"
        val local = address.substring(0, at)
        val domain = address.substring(at + 1).lowercase()
        val shown = if (local.length <= 4) local.take(1) + "…" else local.take(2) + "…" + local.takeLast(2)
        return "${shown.lowercase()}@$domain"
    }

    /** The first address found in [fields], keyed by the field's name, with most of it hidden. */
    fun findAddress(fields: Map<String, String?>): String? {
        for ((name, value) in fields) {
            val match = value?.let { ADDRESS.find(it) } ?: continue
            return "${maskAddress(match.value)} (in $name)"
        }
        return null
    }

    /** The sender's name when it looks like a bank's; otherwise hidden, as it may be a person's. */
    fun senderLabel(title: String?): String = when {
        title.isNullOrBlank() -> "(no sender)"
        BANK_WORDS.containsMatchIn(title) -> maskDigits(title.trim()).take(40)
        else -> "(sender hidden: not a bank name)"
    }

    /** "title 21 · text 40 · bigText 180": which parts the notification has and how long they are. */
    fun partLengths(fields: Map<String, String?>): String =
        fields.entries.filter { !it.value.isNullOrEmpty() }.joinToString(" · ") { "${it.key} ${it.value!!.length}" }
            .ifEmpty { "no text" }

    /** What Android said about a removed notification. */
    fun removalReason(reason: Int): String = when (reason) {
        1 -> "opened (tapped)"
        2 -> "swiped away"
        3 -> "cleared with Clear all"
        8 -> "removed by the mail app (for example, read elsewhere)"
        9 -> "all removed by the mail app"
        12 -> "its group summary was removed"
        else -> "reason $reason"
    }
}
