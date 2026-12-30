package com.pursoth.loopd.background

import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The Kotlin half of the log on this phone (ADR 0014), for Export logs: what
 * ran without a screen, which reminders were posted, how it ended and why
 * Android stopped it. One file a day in [folder], next to the ones Dart
 * writes; Dart (`LogStore`) reads both and deletes them after 30 days. Safe
 * fields only: never message text, amounts, names or titles.
 */
class BackgroundRunLog(private val folder: File, private val now: () -> Date = ::Date) {
    /** Adds [event], under the part of Export logs it belongs to; [at] when it was not now. */
    @Synchronized
    fun add(event: String, part: String = APP, at: Date = now()) {
        val file = File(folder, "${format("yyyy-MM-dd", at)}$SUFFIX")
        try {
            folder.mkdirs()
            if (file.length() > MAX_BYTES) return
            file.appendText("${format("yyyy-MM-dd HH:mm:ss", at)} ${part.padEnd(PART_WIDTH)} ${event.replace('\n', ' ')}\n")
        } catch (e: java.io.IOException) {
            // The log is a diagnostic aid; losing a line must never stop a job.
        }
    }

    /** Every line kept, oldest first. */
    @Synchronized
    fun read(): String =
        folder.listFiles { file -> file.name.endsWith(SUFFIX) }.orEmpty().sortedBy { it.name }.joinToString("") { it.readText() }

    private fun format(pattern: String, at: Date) = SimpleDateFormat(pattern, Locale.US).format(at)

    companion object {
        // The names `LogPart` in Dart knows.
        const val APP = "APP"
        const val SMS = "SMS"
        const val REMIND = "REMIND"
        const val BACKUP = "BACKUP"

        /** The part a background job belongs to, by its kind. */
        fun partOf(kind: String): String = when (kind.substringBefore('.')) {
            "sms", "notice" -> SMS
            "task" -> REMIND
            "backup" -> BACKUP
            else -> APP
        }

        private const val SUFFIX = "-phone.log"
        private const val PART_WIDTH = 6

        /** One day never grows past this, whatever goes wrong. */
        private const val MAX_BYTES = 512 * 1024L
    }
}
