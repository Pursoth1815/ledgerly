package com.pursoth.loopd.share

/** The text shared or selected last, in memory only, until Dart takes it. */
object SharedText {
    /** More than one message needs. Dart reads nothing this long as one. */
    const val MAX_LENGTH = 4000

    /** The text, and whether it came from "Save to Loopd" in a text-selection menu. */
    data class Kept(val text: String, val selected: Boolean)

    private var kept: Kept? = null

    /** False when there is nothing to keep; what was shared before stays. */
    @Synchronized
    fun keep(shared: CharSequence?, selected: Boolean = false): Boolean {
        if (shared.isNullOrBlank()) return false
        kept = Kept(shared.take(MAX_LENGTH).toString(), selected)
        return true
    }

    /** Gives it once. */
    @Synchronized
    fun take(): Kept? = kept.also { kept = null }
}
