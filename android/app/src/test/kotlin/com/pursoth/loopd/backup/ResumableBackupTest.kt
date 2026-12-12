package com.pursoth.loopd.backup

import com.pursoth.loopd.security.FakeKeyWrapper
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import kotlin.random.Random

class ResumableBackupTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val fast = KdfSettings(memoryKib = 1024, iterations = 1, parallelism = 1)
    private lateinit var keys: BackupKeys
    private lateinit var folderDir: File
    private lateinit var folder: DirectoryFolder
    private lateinit var stateFile: File
    private val maxPart = 256L * 1024
    private val run = RunInfo("20261213-020000-c3d4", 1_765_591_200_000, "1.0.0+1", 25)

    @Before
    fun setUp() {
        keys = BackupKeys(FakeKeyWrapper(), File(temp.root, "keys/backup.keyset"), File(temp.root, "keys/backup.pass"), fast)
        keys.setUp("made up passphrase 42".toByteArray())
        folderDir = File(temp.root, "folder")
        folder = DirectoryFolder(folderDir)
        stateFile = File(temp.root, "state/weekly-run.json")
    }

    private fun file(name: String, size: Int, seed: Int): File =
        File(temp.root, name).apply { writeBytes(Random(seed).nextBytes(size)) }

    private fun backup(open: (RunEntry) -> InputStream = { File(it.source).inputStream() }) = ResumableBackup(stateFile, open, maxPart)

    private fun entries(): Pair<List<RunEntry>, List<File>> {
        val db = file("copy.db", 600_000, seed = 4)
        val doc = file("doc.bin", 90_000, seed = 5)
        val list = listOf(
            RunEntry("database", db.length(), mapOf("kind" to "sqlcipher"), db.path),
            RunEntry("file-ab", doc.length(), mapOf("kind" to StoredFiles.KIND, "id" to "ab"), doc.path),
        )
        return list to listOf(db, doc)
    }

    private fun writeAll(b: ResumableBackup): Int {
        var calls = 0
        while (b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder) > 0) calls++
        return calls + 1
    }

    @Test
    fun theSamePlanAsBackUpNow() {
        val sizes = listOf("database" to 700_000L, "small" to 5_000L, "empty" to 0L)
        val plan = BackupPlan.parts(sizes, maxPart)
        assertTrue(plan.size >= 3)
        // Every byte of every entry is in exactly one piece, in order.
        for ((index, entry) in sizes.withIndex()) {
            val pieces = plan.flatten().filter { it.entry == index }
            assertEquals(entry.second, pieces.sumOf { it.size })
            assertEquals(pieces.runningFold(0L) { at, m -> at + m.size }.dropLast(1), pieces.map { it.offset })
        }
        assertEquals("database.000", plan[0][0].member)
    }

    @Test
    fun writesOnePartPerCallThenTheIndexAndItAllReadsBack() {
        val (list, files) = entries()
        val b = backup()
        val parts = b.start(run, "content://tree/loopd", keys.keyId(), list)
        assertTrue("several parts", parts >= 3)
        assertEquals(parts - 1, b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder))
        assertEquals(1, folderDir.list()!!.size)
        assertEquals(parts - 1, writeAll(b))

        val written = b.finish(run.runId, keys.keyId(), keys.streamingAead(), folder, keys.passphraseWrap(), mapOf("database" to mapOf("key" to "cd".repeat(32))))
        assertEquals(parts + 1, written.files.size)
        assertEquals(written.files.sumOf { File(folderDir, it).length() }, written.totalBytes)

        val manifest = BackupReader(folder).verify(written.indexName, keys.streamingAead())
        assertEquals("cd".repeat(32), manifest.entries.first { it.name == "database" }.meta["key"])
        for ((entry, source) in manifest.entries.zip(files)) {
            val out = ByteArrayOutputStream()
            BackupReader(folder).extract(manifest, entry, keys.streamingAead(), out)
            assertArrayEquals(source.readBytes(), out.toByteArray())
        }
        // The record holds no key.
        assertFalse(stateFile.readText().contains("cd".repeat(32)))
        b.end()
        assertNull(b.state())
    }

    @Test
    fun aPartCutShortIsWrittenAgainAndTheRunCarriesOn() {
        val (list, files) = entries()
        val first = backup()
        val parts = first.start(run, "content://tree/loopd", keys.keyId(), list)
        first.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder)

        // Android stops the work while part 2 is being written: the
        // process dies, leaving half a file and no record of it.
        val half = BackupNames.part(run.runId, 2)
        File(folderDir, half).writeBytes(ByteArray(777))

        // The next execution is a new process.
        val next = backup()
        assertEquals(1, next.state()!!.done.size)
        assertEquals(parts - 2, next.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder))
        writeAll(next)
        val written = next.finish(run.runId, keys.keyId(), keys.streamingAead(), folder, keys.passphraseWrap(), emptyMap())
        val manifest = BackupReader(folder).verify(written.indexName, keys.streamingAead())
        val out = ByteArrayOutputStream()
        BackupReader(folder).extract(manifest, manifest.entries[0], keys.streamingAead(), out)
        assertArrayEquals(files[0].readBytes(), out.toByteArray())
    }

    @Test
    fun aWriteThatFailsLeavesNoHalfPart() {
        val (list, _) = entries()
        val b = backup()
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        val failing = object : BackupFolder by folder {
            override fun create(name: String): OutputStream = object : OutputStream() {
                val real = folder.create(name)
                var count = 0
                override fun write(b: Int) {
                    if (++count > 50_000) throw IOException("No space left")
                    real.write(b)
                }

                override fun write(b: ByteArray, off: Int, len: Int) {
                    count += len
                    if (count > 50_000) throw IOException("No space left")
                    real.write(b, off, len)
                }

                override fun close() = real.close()
            }
        }
        try {
            b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), failing)
            fail("expected a failure")
        } catch (e: IOException) {
            assertEquals(0, folderDir.list()?.size ?: 0)
            assertEquals(0, b.state()!!.done.size)
        }
    }

    @Test
    fun finishingAgainReplacesTheIndex() {
        val (list, _) = entries()
        val b = backup()
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        writeAll(b)
        b.finish(run.runId, keys.keyId(), keys.streamingAead(), folder, keys.passphraseWrap(), emptyMap())
        val again = b.finish(run.runId, keys.keyId(), keys.streamingAead(), folder, keys.passphraseWrap(), emptyMap())
        BackupReader(folder).verify(again.indexName, keys.streamingAead())
        assertEquals(again.files.toSet(), folderDir.list()!!.toSet())
    }

    @Test
    fun theIndexWaitsForEveryPart() {
        val (list, _) = entries()
        val b = backup()
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        try {
            b.finish(run.runId, keys.keyId(), keys.streamingAead(), folder, keys.passphraseWrap(), emptyMap())
            fail("expected a refusal")
        } catch (e: BackupException) {
            assertEquals(BackupFailure.WRITE_FAILED, e.failure)
        }
    }

    @Test
    fun aRunThatCannotCarryOnIsSaidSo() {
        val (list, files) = entries()
        val b = backup { if (File(it.source).exists()) File(it.source).inputStream() else throw BackupException(BackupFailure.RUN_LOST, "gone") }
        fun lost(block: () -> Unit) = try {
            block()
            fail("expected run_lost")
        } catch (e: BackupException) {
            assertEquals(BackupFailure.RUN_LOST, e.failure)
        }

        // No run yet, or another one.
        lost { b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder) }
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        lost { b.writeNext("20261206-020000-ffff", keys.keyId(), keys.streamingAead(), folder) }
        // A new passphrase made a new backup key.
        lost { b.writeNext(run.runId, "00".repeat(16), keys.streamingAead(), folder) }
        // The database copy is gone.
        files[0].delete()
        lost { b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder) }
        assertEquals(0, folderDir.list()?.size ?: 0)
    }

    @Test
    fun abandoningRemovesTheRunsFilesOnly() {
        val (list, _) = entries()
        folderDir.mkdirs()
        File(folderDir, "loopd-20261206-020000-ffff.lpdb").writeText("an older backup")
        File(folderDir, "notes.txt").writeText("not Loopd's")
        val b = backup()
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder)
        b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder)

        // A record of another run is only forgotten.
        b.abandon("20261206-020000-ffff") { folder }
        assertNull(b.state())
        assertEquals("its two parts stay", 4, folderDir.list()!!.size)
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder)
        b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder)

        b.abandon(run.runId) { folder }
        assertEquals(setOf("loopd-20261206-020000-ffff.lpdb", "notes.txt"), folderDir.list()!!.toSet())
        assertNull(b.state())
        assertFalse(stateFile.exists())

        // Nothing in progress, or a folder that can't be reached: only the record goes.
        b.abandon(run.runId) { folder }
        b.start(run, "content://tree/loopd", keys.keyId(), list)
        b.writeNext(run.runId, keys.keyId(), keys.streamingAead(), folder)
        b.abandon(run.runId) { null }
        assertNull(b.state())
    }

    @Test
    fun aDamagedRecordCountsAsNone() {
        stateFile.parentFile!!.mkdirs()
        stateFile.writeText("{not json")
        assertNull(backup().state())
    }
}
