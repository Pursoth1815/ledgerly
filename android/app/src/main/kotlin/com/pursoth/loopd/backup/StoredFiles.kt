package com.pursoth.loopd.backup

import com.google.crypto.tink.StreamingAead
import com.pursoth.loopd.files.FileException
import com.pursoth.loopd.files.FileStore
import java.io.ByteArrayOutputStream

/**
 * The stored files (tickets and Vault documents, ADR 0010) in a backup, and
 * putting them back on a new phone (ADR 0011).
 *
 * Each goes in as its own entry, `file-<id>`, of kind [KIND]. Backups made
 * before the Vault used [OLD_KIND] for ticket files; both are restored.
 */
object StoredFiles {
    const val KIND = "stored_file"
    const val OLD_KIND = "ticket_file"
    const val PREFIX = "file-"

    /** What [entries] left out, for the log: counts only, never ids. */
    data class Added(val entries: List<SourceEntry>, val skipped: Int)

    /**
     * The files to seal in, decrypted as they are read. One missing or
     * unreadable on this phone is left out, so it never stops the backup of
     * everything else.
     */
    fun entries(store: FileStore, ids: List<String>): Added {
        val unique = ids.distinct()
        val entries = unique.mapNotNull { id ->
            runCatching {
                if (!store.has(id)) return@runCatching null
                SourceEntry(PREFIX + id, store.plainSize(id), mapOf("kind" to KIND, "id" to id)) { store.openPlain(id) }
            }.getOrNull()
        }
        return Added(entries, unique.size - entries.size)
    }

    /**
     * Every stored file in [manifest], extracted and encrypted again with
     * [store]'s key under the same id, so the restored tickets and documents
     * find them. Returns how many were put back.
     */
    fun restore(reader: BackupReader, manifest: Manifest, aead: StreamingAead, store: FileStore): Long {
        var count = 0L
        for (entry in manifest.entries) {
            val kind = entry.meta["kind"]
            if (kind != KIND && kind != OLD_KIND) continue
            val id = entry.meta["id"] ?: continue
            if (entry.size !in 1..FileStore.MAX_BYTES) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "A stored file is the wrong size")
            }
            // In memory only (at most 20 MB), checked whole, then encrypted
            // with this phone's key: no plain copy on disk.
            val plain = ByteArrayOutputStream(entry.size.toInt())
            reader.extract(manifest, entry, aead, plain)
            if (plain.size().toLong() != entry.size) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "A stored file came out the wrong size")
            }
            try {
                store.restore(id, plain.toByteArray().inputStream())
            } catch (e: FileException) {
                throw BackupException(BackupFailure.WRITE_FAILED, "A stored file could not be kept", e)
            }
            count++
        }
        return count
    }
}
