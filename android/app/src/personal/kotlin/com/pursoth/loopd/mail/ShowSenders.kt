package com.pursoth.loopd.mail

/** Where BookMyShow and District send their booking emails from (ADR 0023). */
object ShowSenders {
    val domains = listOf("bookmyshow.com", "bookmyshow.email", "district.in")

    fun isShow(from: String): Boolean = BankSenders.isFrom(from, domains)
}
