package com.pursoth.loopd.files

import com.pursoth.loopd.security.FakeKeyWrapper
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayInputStream
import java.io.File

/**
 * Ticket files on the JVM: a photo goes in encrypted and comes back as it
 * was. PDF pages need Android's renderer, so they are checked on the phone.
 */
class FileStoreTest {
    @get:Rule
    val dir = TemporaryFolder()

    private lateinit var wrapper: FakeKeyWrapper
    private lateinit var folder: File
    private lateinit var temp: File
    private lateinit var keyset: File

    private val photo = ByteArray(PHOTO_SIZE) { (it % 97).toByte() }

    private fun store() = FileStore(folder, temp, FileKeys(wrapper, keyset))

    @Before
    fun setUp() {
        wrapper = FakeKeyWrapper()
        folder = File(dir.root, "files")
        temp = File(dir.root, "vault_tmp")
        keyset = File(dir.root, "keys/files.keyset")
    }

    private fun expectFailure(failure: FileFailure, block: () -> Unit) {
        try {
            block()
            fail("expected $failure")
        } catch (e: FileException) {
            assertEquals(failure, e.failure)
        }
    }

    @Test
    fun aPhotoIsKeptEncryptedAndOpensAsItWas() {
        val stored = store().store(ByteArrayInputStream(photo), FileStore.IMAGE)
        assertTrue(Regex("^[0-9a-f]{32}$").matches(stored.id))
        assertEquals(1, stored.pages)
        assertEquals(photo.size.toLong(), stored.bytes)
        val onDisk = File(folder, "${stored.id}.bin").readBytes()
        assertFalse(onDisk.toList().windowed(64).contains(photo.copyOfRange(0, 64).toList()))
        assertTrue(temp.listFiles().isNullOrEmpty())
        // A new store, as after a restart, opens it with the saved key.
        assertArrayEquals(photo, store().open(stored.id, WIDTH).single())
        assertTrue(temp.listFiles().isNullOrEmpty())
    }

    @Test
    fun aFileMovedToAnotherIdDoesNotOpen() {
        val store = store()
        val first = store.store(ByteArrayInputStream(photo), FileStore.IMAGE)
        val second = store.store(ByteArrayInputStream(photo), FileStore.IMAGE)
        File(folder, "${first.id}.bin").copyTo(File(folder, "${second.id}.bin"), overwrite = true)
        expectFailure(FileFailure.UNREADABLE) { store.open(second.id, WIDTH) }
    }

    @Test
    fun tooBigEmptyAndMissingAreRefused() {
        val store = store()
        expectFailure(FileFailure.TOO_BIG) {
            store.store(ByteArrayInputStream(ByteArray((FileStore.MAX_BYTES + 1).toInt())), FileStore.IMAGE)
        }
        expectFailure(FileFailure.UNREADABLE) { store.store(ByteArrayInputStream(ByteArray(0)), FileStore.IMAGE) }
        expectFailure(FileFailure.MISSING) { store.open("0".repeat(32), WIDTH) }
        expectFailure(FileFailure.MISSING) { store.open("../keys/files", WIDTH) }
        assertTrue(folder.listFiles().isNullOrEmpty())
        assertTrue(temp.listFiles().isNullOrEmpty())
    }

    @Test
    fun onlyPdfsAndPhotosAreTaken() {
        assertEquals(FileStore.PDF, FileStore.kindOf("application/pdf"))
        assertEquals(FileStore.PDF, FileStore.kindOf("Ticket.PDF"))
        assertEquals(FileStore.IMAGE, FileStore.kindOf("image/jpeg"))
        assertEquals(FileStore.IMAGE, FileStore.kindOf("ticket.png"))
        expectFailure(FileFailure.UNSUPPORTED) { FileStore.kindOf("text/plain") }
        expectFailure(FileFailure.UNSUPPORTED) { FileStore.kindOf(null) }
    }

    @Test
    fun theSweepKeepsWhatIsUsedAndWhatIsNew() {
        val store = store()
        val used = store.store(ByteArrayInputStream(photo), FileStore.IMAGE)
        val unused = store.store(ByteArrayInputStream(photo), FileStore.IMAGE)
        // Written in this run: kept, as a sheet may not be saved yet.
        store.keepOnly(setOf(used.id))
        assertTrue(File(folder, "${unused.id}.bin").exists())
        // From an earlier run: swept.
        File(folder, "${unused.id}.bin").setLastModified(0)
        File(folder, "${used.id}.bin").setLastModified(0)
        File(temp.also { it.mkdirs() }, "left-over").apply { writeText("x") }.setLastModified(0)
        // A copy being read right now, as the sweep runs at the start.
        val reading = File(temp, "being-read").apply { writeText("x") }
        store.keepOnly(setOf(used.id))
        assertFalse(File(folder, "${unused.id}.bin").exists())
        assertTrue(File(folder, "${used.id}.bin").exists())
        assertFalse(File(temp, "left-over").exists())
        assertTrue(reading.exists())
    }

    @Test
    fun aBackupReadsAFilePlainAndAnotherPhoneKeepsItUnderItsOwnKey() {
        val stored = store().store(ByteArrayInputStream(photo), FileStore.IMAGE)
        assertTrue(store().has(stored.id))
        assertFalse(store().has("0".repeat(32)))
        assertFalse(store().has("../keys/files"))
        assertEquals(photo.size.toLong(), store().plainSize(stored.id))
        val plain = store().openPlain(stored.id).use { it.readBytes() }
        assertArrayEquals(photo, plain)
        assertTrue(temp.listFiles().isNullOrEmpty())

        // Another phone: its own folder and its own key.
        val other = FileStore(File(dir.root, "other/files"), File(dir.root, "other/tmp"), FileKeys(FakeKeyWrapper(), File(dir.root, "other/keys/files.keyset")))
        other.restore(stored.id, ByteArrayInputStream(plain))
        assertArrayEquals(photo, other.open(stored.id, WIDTH).single())
        assertFalse(File(dir.root, "other/files/${stored.id}.part").exists())
        // Its copy is not the first phone's bytes: a key of its own.
        assertFalse(File(dir.root, "other/files/${stored.id}.bin").readBytes().contentEquals(File(folder, "${stored.id}.bin").readBytes()))
        // Restored again, it is replaced, not doubled.
        other.restore(stored.id, ByteArrayInputStream(plain))
        assertEquals(1, File(dir.root, "other/files").listFiles()!!.size)
        expectFailure(FileFailure.MISSING) { store().openPlain("0".repeat(32)) }
    }

    @Test
    fun aKeyThatCannotBeOpenedIsNeverReplaced() {
        store().store(ByteArrayInputStream(photo), FileStore.IMAGE)
        val saved = keyset.readBytes()
        wrapper.forgetKey()
        expectFailure(FileFailure.KEYSTORE_UNAVAILABLE) { store().store(ByteArrayInputStream(photo), FileStore.IMAGE) }
        assertArrayEquals(saved, keyset.readBytes())
    }

    @Test
    fun shareKnowsTheFileTypeFromItsFirstBytes() {
        fun head(text: String) = text.toByteArray(Charsets.ISO_8859_1)
        assertEquals(FileType("application/pdf", "pdf"), FileStore.typeOfHead(head("%PDF-1.7\n")))
        assertEquals(FileType("image/png", "png"), FileStore.typeOfHead(head("\u0089PNG\r\n\u001a\n")))
        assertEquals(FileType("image/webp", "webp"), FileStore.typeOfHead(head("RIFF\u0000\u0000\u0000\u0000WEBP")))
        assertEquals(FileType("image/heic", "heic"), FileStore.typeOfHead(head("\u0000\u0000\u0000\u0018ftypheic")))
        assertEquals(FileType("image/jpeg", "jpg"), FileStore.typeOfHead(byteArrayOf(-1, -40, -1, -32)))
        assertEquals(FileType("image/jpeg", "jpg"), FileStore.typeOfHead(ByteArray(0)))
        // A stored photo, read back through its encryption.
        val stored = store().store(ByteArrayInputStream(photo), FileStore.IMAGE)
        assertEquals(FileType("image/jpeg", "jpg"), store().typeOf(stored.id))
    }

    private companion object {
        const val PHOTO_SIZE = 3 * 65_536 + 7
        const val WIDTH = 2 * 360
    }
}
