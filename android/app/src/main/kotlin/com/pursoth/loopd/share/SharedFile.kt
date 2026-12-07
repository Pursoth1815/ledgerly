package com.pursoth.loopd.share

import com.pursoth.loopd.files.FileFailure
import com.pursoth.loopd.files.StoredFile

/**
 * The ticket PDF or photo shared into Loopd last, already encrypted, until
 * Dart takes it. Only its id and kind are kept here, in memory.
 */
object SharedFile {
    private var file: StoredFile? = null
    private var failure: FileFailure? = null

    @Synchronized
    fun keep(stored: StoredFile) {
        file = stored
        failure = null
    }

    @Synchronized
    fun fail(reason: FileFailure) {
        file = null
        failure = reason
    }

    /** The id of the file waiting to be taken, which the start sweep keeps. */
    @Synchronized
    fun pendingId(): String? = file?.id

    /** Gives it once: the file, or why it could not be kept. */
    @Synchronized
    fun take(): Pair<StoredFile?, FileFailure?>? {
        if (file == null && failure == null) return null
        return (file to failure).also {
            file = null
            failure = null
        }
    }
}
