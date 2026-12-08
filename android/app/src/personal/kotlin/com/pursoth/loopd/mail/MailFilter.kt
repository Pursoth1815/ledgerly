package com.pursoth.loopd.mail

/**
 * Which mail notifications Loopd reads (Phase 6, ADR 0018). Plain Kotlin,
 * so it runs in JVM tests. Only a mail app's notification, not a group's
 * summary copy, sent to a saved alert email, whose text may be a payment,
 * is passed on. Every other notification is dropped at once and never
 * stored or logged.
 */
object MailFilter {
    /** Mail apps whose notifications are looked at. */
    val MAIL_APPS = setOf(
        "com.google.android.gm",
        "com.google.android.gm.lite",
        "com.microsoft.office.outlook",
        "com.samsung.android.email.provider",
        "com.yahoo.mobile.client.android.mail",
        "com.zoho.mail",
        "ch.protonmail.android",
    )

    /** Android's own category for an email notification. */
    const val EMAIL_CATEGORY = "email"

    fun isMail(packageName: String, category: String?): Boolean =
        packageName in MAIL_APPS || category == EMAIL_CATEGORY

    private val ADDRESS = Regex("""[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}""")

    private val AMOUNT = Regex("""(?i)(?:rs\.?|inr|₹)\s*[0-9][0-9,]*(?:\.[0-9]{1,2})?""")

    /**
     * The address the email was sent to, in lower case. Gmail shows the
     * receiving account in the sub-text (spike, ADR 0018); the email's body
     * also names the bank's own address, so it is never looked in.
     */
    fun receivingAddress(subText: String?, summaryText: String?): String? =
        sequenceOf(subText, summaryText).firstNotNullOfOrNull { field -> field?.let { ADDRESS.find(it)?.value?.lowercase() } }

    /** The email's text: Gmail's expanded text holds the whole email. */
    fun textOf(bigText: String?, text: String?, lines: List<String>?): String? =
        sequenceOf(bigText, lines?.joinToString("\n"), text).firstOrNull { !it.isNullOrBlank() }

    /** A payment names an amount; the parser decides the rest in Dart. */
    fun mayBePayment(text: String): Boolean = AMOUNT.containsMatchIn(text)

    /** Whether a notification is passed on to Dart. */
    fun wanted(
        packageName: String,
        category: String?,
        isGroupSummary: Boolean,
        address: String?,
        text: String?,
        addresses: Set<String>,
    ): Boolean =
        isMail(packageName, category) &&
            !isGroupSummary &&
            address != null &&
            address in addresses &&
            text != null &&
            mayBePayment(text)
}
