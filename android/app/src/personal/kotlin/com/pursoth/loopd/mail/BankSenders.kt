package com.pursoth.loopd.mail

/**
 * Where Indian banks send alert emails from (Phase 6, ADR 0019). Loopd asks
 * Gmail only for mail from these, and checks the From address again itself.
 * `bank.in` is the domain the RBI gave every Indian bank; the others are the
 * older domains still in use. Add one here when a bank starts writing from a
 * new one.
 */
object BankSenders {
    val domains = listOf(
        "bank.in",
        "icicibank.com",
        "hdfcbank.net",
        "hdfcbank.com",
        "sbicard.com",
        "sbi.co.in",
        "rblbank.com",
        "yesbank.in",
        "yesbank.co.in",
        "indianbank.in",
        "indianbank.co.in",
        "federalbank.co.in",
        "axisbank.com",
        "kotak.com",
    )

    /** The address in a From header, in lower case. */
    fun addressOf(from: String): String? {
        val inBrackets = Regex("<([^<>\\s]+@[^<>\\s]+)>").find(from)?.groupValues?.get(1)
        val bare = Regex("[^\\s<>\"]+@[^\\s<>\"]+").find(from)?.value
        return (inBrackets ?: bare)?.lowercase()
    }

    /** The From header's name, such as "YES BANK Alerts", or else its address. */
    fun nameOf(from: String): String {
        val name = from.substringBefore('<').trim().trim('"').trim()
        return name.ifEmpty { addressOf(from) ?: from.trim() }
    }

    fun isBank(from: String): Boolean = isFrom(from, domains)

    /** Whether the address in [from] is at one of [domains], or under one. */
    fun isFrom(from: String, domains: List<String>): Boolean {
        val domain = addressOf(from)?.substringAfterLast('@') ?: return false
        return domains.any { domain == it || domain.endsWith(".$it") }
    }
}
