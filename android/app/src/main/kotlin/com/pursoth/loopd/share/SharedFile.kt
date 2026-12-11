package com.pursoth.loopd.share

import com.pursoth.loopd.files.FileFailure
import com.pursoth.loopd.files.StoredFile

/**
 * The PDF or photo shared into Loopd last, already encrypted, until Dart
 * takes it and asks Ticket or Document (mockup V9). Only its id, kind and
 * own name are kept here, in memory.
 */
object SharedFile {
    private var file: StoredFile? = null
    private var name: String? = null
    private var failure: FileFailure? = null

    @Synchronized
    fun keep(stored: StoredFile, ownName: String? = null) {
        file = stored
        name = ownName
        failure = null
    }

    @Synchronized
    fun fail(reason: FileFailure) {
        file = null
        name = null
        failure = reason
    }

    /** The id of the file waiting to be taken, which the start sweep keeps. */
    @Synchronized
    fun pendingId(): String? = file?.id

    /** Gives it once: the file and its own name, or why it could not be kept. */
    @Synchronized
    fun take(): Triple<StoredFile?, String?, FileFailure?>? {
        if (file == null && failure == null) return null
        return Triple(file, name, failure).also {
            file = null
            name = null
            failure = null
        }
    }
}
