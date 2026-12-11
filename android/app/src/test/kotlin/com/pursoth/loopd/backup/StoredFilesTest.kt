package com.pursoth.loopd.backup

import com.pursoth.loopd.files.FileKeys
import com.pursoth.loopd.files.FileStore
import com.pursoth.loopd.security.FakeKeyWrapper
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File

/**
 * The whole round trip for stored files (ADR 0010, ADR 0011): a ticket and a
 * Vault document on one phone go into a backup, and come back on a phone
 * with other keys, under the same ids, byte for byte.
 */
class StoredFilesTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val fast = KdfSettings(memoryKib = 1024, iterations = 1, parallelism = 1)
    private val passphrase = "made up passphrase 42".toByteArray()
    private lateinit var folderDir: File
    private lateinit var folder: DirectoryFolder

    private val ticket = ByteArray(70_001) { (it % 89).toByte() }
    private val document = ByteArray(3 * 65_536 + 11) { (it % 97 + 3).toByte() }

    @Before
    fun setUp() {
        folderDir = File(temp.root, "folder")
        folder = DirectoryFolder(folderDir)
    }

    /** One phone's file store, with its own key. */
    private fun phone(name: String): FileStore = File(temp.root, name).let {
        FileStore(File(it, "files"), File(it, "tmp"), FileKeys(FakeKeyWrapper(), File(it, "keys/files.keyset")))
    }

    private fun backupKeys(): BackupKeys =
        BackupKeys(FakeKeyWrapper(), File(temp.root, "a/keys/backup.keyset"), File(temp.root, "a/keys/backup.pass"), fast)
            .apply { setUp(passphrase) }

    private fun write(keys: BackupKeys, entries: List<SourceEntry>): WrittenBackup =
        BackupWriter(keys.streamingAead(), folder).write(
            RunInfo("20261211-0900-a1b2", 1_765_443_600_000, "1.0.0+1", 25),
            entries,
            keys.passphraseWrap(),
        )

    private fun database(): SourceEntry =
        SourceEntry("database", File(temp.root, "loopd.db").apply { writeBytes(ByteArray(4096) { 7 }) }, mapOf("kind" to "sqlcipher"))

    /** On the new phone: only the passphrase opens it. */
    private fun open(written: WrittenBackup): Triple<BackupReader, Manifest, com.google.crypto.tink.StreamingAead> {
        val reader = BackupReader(folder)
        val aead = BackupKeys.open(reader.header(written.indexName), passphrase)
        return Triple(reader, reader.verify(written.indexName, aead), aead)
    }

    @Test
    fun aTicketAndAVaultDocumentComeBackOnANewPhone() {
        val phoneA = phone("a")
        val ticketId = phoneA.store(ByteArrayInputStream(ticket), FileStore.IMAGE).id
        val documentId = phoneA.store(ByteArrayInputStream(document), FileStore.IMAGE).id
        val added = StoredFiles.entries(phoneA, listOf(documentId, ticketId, "0".repeat(32), ticketId))
        assertEquals(2, added.entries.size)
        assertEquals(1, added.skipped) // the missing one, not the repeat
        assertTrue(added.entries.all { it.meta["kind"] == StoredFiles.KIND })

        val written = write(backupKeys(), listOf(database()) + added.entries)
        for (name in written.files) {
            val bytes = File(folderDir, name).readBytes()
            assertFalse("plain ticket in $name", bytes.containsSlice(ticket.copyOfRange(2048, 2112)))
            assertFalse("plain document in $name", bytes.containsSlice(document.copyOfRange(2048, 2112)))
        }

        val phoneB = phone("b")
        assertFalse(phoneB.has(ticketId))
        val (reader, manifest, aead) = open(written)
        assertEquals(2L, StoredFiles.restore(reader, manifest, aead, phoneB))

        assertArrayEquals(ticket, phoneB.openPlain(ticketId).use { it.readBytes() })
        assertArrayEquals(document, phoneB.openPlain(documentId).use { it.readBytes() })
        // Encrypted again with phone B's own key, not copied.
        val onB = File(temp.root, "b/files/$documentId.bin").readBytes()
        val onA = File(temp.root, "a/files/$documentId.bin").readBytes()
        assertFalse(onB.contentEquals(onA))
        assertFalse(onB.containsSlice(document.copyOfRange(2048, 2112)))
    }

    @Test
    fun aTicketFileFromAnOlderBackupIsStillRestored() {
        val id = "1".repeat(32)
        val old = SourceEntry(StoredFiles.PREFIX + id, ticket.size.toLong(), mapOf("kind" to StoredFiles.OLD_KIND, "id" to id)) {
            ByteArrayInputStream(ticket)
        }
        val written = write(backupKeys(), listOf(database(), old))

        val phoneB = phone("b")
        val (reader, manifest, aead) = open(written)
        assertEquals(1L, StoredFiles.restore(reader, manifest, aead, phoneB))
        assertArrayEquals(ticket, phoneB.openPlain(id).use { it.readBytes() })
    }

    @Test
    fun theDatabaseAloneRestoresNoFiles() {
        val written = write(backupKeys(), listOf(database()))
        val phoneB = phone("b")
        val (reader, manifest, aead) = open(written)
        assertEquals(0L, StoredFiles.restore(reader, manifest, aead, phoneB))
        val out = ByteArrayOutputStream()
        reader.extract(manifest, manifest.entries.single(), aead, out)
        assertEquals(4096, out.size())
    }

    private fun ByteArray.containsSlice(slice: ByteArray): Boolean =
        (0..size - slice.size).any { start -> slice.indices.all { this[start + it] == slice[it] } }
}
