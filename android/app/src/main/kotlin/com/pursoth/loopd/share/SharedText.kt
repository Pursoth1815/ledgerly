package com.pursoth.loopd.share

/** The text shared last, in memory only, until Dart takes it. */
object SharedText {
    /** More than one message needs. Dart reads nothing this long as one. */
    const val MAX_LENGTH = 4000

    private var text: String? = null

    /** False when there is nothing to keep; what was shared before stays. */
    @Synchronized
    fun keep(shared: CharSequence?): Boolean {
        if (shared.isNullOrBlank()) return false
        text = shared.take(MAX_LENGTH).toString()
        return true
    }

    /** Gives it once. */
    @Synchronized
    fun take(): String? = text.also { text = null }
}
