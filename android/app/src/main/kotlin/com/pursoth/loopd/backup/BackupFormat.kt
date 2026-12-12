package com.pursoth.loopd.backup

import com.google.crypto.tink.StreamingAead
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.Closeable
import java.io.DataInputStream
import java.io.EOFException
import java.io.File
import java.io.FileInputStream
import java.io.FilterInputStream
import java.io.FilterOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.GeneralSecurityException
import java.security.MessageDigest

/*
 * Backup format version 1 (ADR 0011):
 *
 *   loopd-<run>.lpdb         "LPDB", format version, the passphrase wrap (Argon2id
 *                            settings, salt, key id, wrapped backup key), then a
 *                            Tink stream (associated data: everything before it)
 *                            holding the manifest as JSON
 *   loopd-<run>-pNNNN.lpdp   Tink streams (associated data: run id and part
 *                            number), each holding a tar of whole entries; an
 *                            entry larger than a part is split into numbered
 *                            members
 *
 * The index is written last: a run without a readable index is not a backup.
 */

/** One part file, as the manifest records it. */
data class PartInfo(val name: String, val size: Long, val sha256: String)

/** Where one piece of an entry lives. */
data class MemberRef(val part: Int, val member: String, val size: Long)

/** One thing backed up, such as the database, with how to open it ([meta]). */
data class EntryInfo(val name: String, val size: Long, val members: List<MemberRef>, val meta: Map<String, String>)

data class Manifest(
    val runId: String,
    val createdAt: Long,
    val appVersion: String,
    val schemaVersion: Int,
    val parts: List<PartInfo>,
    val entries: List<EntryInfo>,
) {
    fun toJson(): String = JSONObject()
        .put("format", FORMAT_VERSION)
        .put("runId", runId)
        .put("createdAt", createdAt)
        .put("appVersion", appVersion)
        .put("schemaVersion", schemaVersion)
        .put("parts", JSONArray(parts.map { JSONObject().put("name", it.name).put("size", it.size).put("sha256", it.sha256) }))
        .put(
            "entries",
            JSONArray(
                entries.map { e ->
                    JSONObject()
                        .put("name", e.name)
                        .put("size", e.size)
                        .put("members", JSONArray(e.members.map { JSONObject().put("part", it.part).put("member", it.member).put("size", it.size) }))
                        .put("meta", JSONObject(e.meta))
                },
            ),
        )
        .toString()

    companion object {
        const val FORMAT_VERSION = 1

        fun fromJson(text: String): Manifest {
            val o = JSONObject(text)
            if (o.getInt("format") != FORMAT_VERSION) throw IOException("Unknown manifest format")
            val parts = o.getJSONArray("parts").let { a ->
                (0 until a.length()).map { a.getJSONObject(it).let { p -> PartInfo(p.getString("name"), p.getLong("size"), p.getString("sha256")) } }
            }
            val entries = o.getJSONArray("entries").let { a ->
                (0 until a.length()).map { i ->
                    val e = a.getJSONObject(i)
                    val members = e.getJSONArray("members").let { m ->
                        (0 until m.length()).map { m.getJSONObject(it).let { r -> MemberRef(r.getInt("part"), r.getString("member"), r.getLong("size")) } }
                    }
                    val metaObject = e.getJSONObject("meta")
                    val meta = metaObject.keys().asSequence().associateWith { metaObject.getString(it) }
                    EntryInfo(e.getString("name"), e.getLong("size"), members, meta)
                }
            }
            return Manifest(o.getString("runId"), o.getLong("createdAt"), o.getString("appVersion"), o.getInt("schemaVersion"), parts, entries)
        }
    }
}

object BackupNames {
    fun index(runId: String) = "loopd-$runId.lpdb"

    fun part(runId: String, number: Int) = "loopd-$runId-p%04d.lpdp".format(number)

    /** Associated data that ties a part to its run and place. */
    fun partAd(runId: String, number: Int): ByteArray = "loopd/backup/part/v1:$runId:$number".toByteArray(Charsets.UTF_8)

    private val MAGIC = "LPDB".toByteArray(Charsets.US_ASCII)

    fun header(wrap: PassphraseWrap): ByteArray = MAGIC + byteArrayOf(Manifest.FORMAT_VERSION.toByte()) + BackupKeys.encode(wrap)

    /** Reads the header off the start of an index stream: its bytes and the passphrase wrap. */
    fun readHeader(input: InputStream): Pair<ByteArray, PassphraseWrap> {
        val data = DataInputStream(input)
        try {
            val magic = ByteArray(4).also(data::readFully)
            if (!magic.contentEquals(MAGIC)) throw BackupException(BackupFailure.NOT_A_BACKUP, "Not a Loopd backup")
            if (data.readByte().toInt() != Manifest.FORMAT_VERSION) {
                throw BackupException(BackupFailure.NOT_A_BACKUP, "Made by a newer Loopd")
            }
            val wrapStart = ByteArrayOutputStream()
            wrapStart.write(data.readByte().toInt())
            val fixed = ByteArray(4 * 3 + 16 + 16).also(data::readFully)
            wrapStart.write(fixed)
            val size = data.readInt()
            if (size !in 1..64 * 1024) throw BackupException(BackupFailure.NOT_A_BACKUP, "Damaged header")
            java.io.DataOutputStream(wrapStart).writeInt(size)
            wrapStart.write(ByteArray(size).also(data::readFully))
            val wrap = BackupKeys.decode(wrapStart.toByteArray())
            return header(wrap) to wrap
        } catch (e: IOException) {
            throw BackupException(BackupFailure.NOT_A_BACKUP, "Not a Loopd backup", e)
        }
    }
}

/** One backup found in a folder, from its file names alone (no key needed). */
data class FoundBackup(val indexName: String, val runId: String, val parts: Int, val totalBytes: Long)

/** The backups in [folder], newest first: each index with its parts. Other files are ignored. */
fun findBackups(folder: BackupFolder): List<FoundBackup> {
    val sizes = folder.sizes()
    return sizes.keys
        .filter { it.startsWith("loopd-") && it.endsWith(".lpdb") }
        .map { index ->
            val runId = index.removePrefix("loopd-").removeSuffix(".lpdb")
            val parts = sizes.keys.filter { it.startsWith("loopd-$runId-p") && it.endsWith(".lpdp") }
            FoundBackup(index, runId, parts.size, sizes.getValue(index) + parts.sumOf { sizes.getValue(it) })
        }
        .sortedByDescending { it.runId }
}

/**
 * Something to back up, under [name], with what is needed to open it: [size]
 * plain bytes, read from [open]. A stored file is decrypted as it is read, so
 * no plain copy is ever written (ADR 0010).
 */
class SourceEntry(val name: String, val size: Long, val meta: Map<String, String>, val open: () -> InputStream) {
    /** A file on disk, such as the database copy. */
    constructor(name: String, file: File, meta: Map<String, String>) : this(name, file.length(), meta, { FileInputStream(file) })
}

data class RunInfo(val runId: String, val createdAt: Long, val appVersion: String, val schemaVersion: Int)

data class WrittenBackup(val indexName: String, val files: List<String>, val totalBytes: Long)

/** One piece of entry number [entry] in a part: [size] bytes from [offset], as tar member [member]. */
data class PlannedMember(val entry: Int, val member: String, val offset: Long, val size: Long)

/**
 * Which pieces of which entries go into which part, worked out from their
 * names and sizes alone, before anything is written (ADR 0011). Parts hold
 * whole entries up to about `maxPartBytes`; a larger entry is split into
 * numbered members.
 */
object BackupPlan {
    /** Below this, a new part is started instead of a sliver. */
    const val MIN_PIECE = 64L * 1024

    /** The parts, in order: each one's members. */
    fun parts(entries: List<Pair<String, Long>>, maxPartBytes: Long): List<List<PlannedMember>> {
        val parts = mutableListOf<List<PlannedMember>>()
        var open: MutableList<PlannedMember>? = null
        var plainBytes = 0L

        fun closePart() {
            open?.let { parts += it }
            open = null
            plainBytes = 0
        }

        entries.forEachIndexed { index, (name, total) ->
            var left = total
            var offset = 0L
            var piece = 0
            do {
                if (open == null) open = mutableListOf()
                var room = maxPartBytes - plainBytes - TarWriter.BLOCK
                if (room < MIN_PIECE && plainBytes > 0) {
                    closePart()
                    open = mutableListOf()
                    room = maxPartBytes - TarWriter.BLOCK
                }
                val size = minOf(left, room)
                open!! += PlannedMember(index, "%s.%03d".format(name, piece++), offset, size)
                plainBytes += TarWriter.memberBytes(size)
                left -= size
                offset += size
            } while (left > 0)
        }
        closePart()
        return parts
    }

    /** What the manifest says of each entry: where its pieces are. */
    fun entryInfos(entries: List<Triple<String, Long, Map<String, String>>>, parts: List<List<PlannedMember>>): List<EntryInfo> {
        val members = entries.indices.map { mutableListOf<MemberRef>() }
        parts.forEachIndexed { i, part -> for (m in part) members[m.entry] += MemberRef(i + 1, m.member, m.size) }
        return entries.mapIndexed { i, (name, size, meta) -> EntryInfo(name, size, members[i], meta) }
    }
}

/**
 * Reads entries piece by piece for the parts. One stream stays open, so the
 * pieces of an entry that follow each other are read straight on; a piece
 * further in (a run resumed in a later part) is reached by skipping.
 */
class EntryReader(private val sizes: List<Long>, private val open: (Int) -> InputStream) : Closeable {
    private var entry = -1
    private var position = 0L
    private var stream: InputStream? = null

    /** The stream for [m], at its offset. */
    fun at(m: PlannedMember): InputStream {
        if (entry != m.entry || position != m.offset) {
            close()
            val input = open(m.entry)
            entry = m.entry
            stream = input
            try {
                input.skipNBytes(m.offset)
            } catch (e: EOFException) {
                throw IOException("Entry ${m.entry} is shorter than it was", e)
            }
            position = m.offset
        }
        return stream!!
    }

    /** After [m] was read: at the entry's end, checks that nothing more follows. */
    fun read(m: PlannedMember) {
        position = m.offset + m.size
        if (position == sizes[m.entry]) {
            // More than it said: the entry changed while it was read.
            if (stream!!.read() >= 0) throw IOException("${m.member} is longer than ${sizes[m.entry]} bytes")
            close()
        }
    }

    override fun close() {
        stream?.let { runCatching { it.close() } }
        stream = null
        entry = -1
        position = 0
    }
}

/**
 * Writes backups into [folder]: the parts first, the index last. [write] does
 * a whole run at once (Back up now); [writePart] and [writeIndex] let the
 * weekly backup write one part at a time ([ResumableBackup]).
 */
class BackupWriter(
    private val aead: StreamingAead,
    private val folder: BackupFolder,
    private val maxPartBytes: Long = 64L * 1024 * 1024,
) {
    /** Writes the run; if anything fails, removes the files it made and rethrows. */
    fun write(run: RunInfo, entries: List<SourceEntry>, wrap: PassphraseWrap): WrittenBackup {
        val created = mutableListOf<String>()
        try {
            val plan = BackupPlan.parts(entries.map { it.name to it.size }, maxPartBytes)
            val parts = EntryReader(entries.map { it.size }) { entries[it].open() }.use { reader ->
                plan.mapIndexed { i, members ->
                    created += BackupNames.part(run.runId, i + 1)
                    writePart(run.runId, i + 1, members, reader)
                }
            }
            created += BackupNames.index(run.runId)
            val infos = BackupPlan.entryInfos(entries.map { Triple(it.name, it.size, it.meta) }, plan)
            return writeIndex(run, parts, infos, wrap)
        } catch (e: Throwable) {
            for (name in created) runCatching { folder.delete(name) }
            throw e
        }
    }

    /** Writes part [number] of [runId], holding [members] read through [reader]. */
    fun writePart(runId: String, number: Int, members: List<PlannedMember>, reader: EntryReader): PartInfo {
        val name = BackupNames.part(runId, number)
        val counter = CountingDigestOutputStream(folder.create(name))
        val encrypting = try {
            aead.newEncryptingStream(counter, BackupNames.partAd(runId, number))
        } catch (e: GeneralSecurityException) {
            counter.close()
            throw BackupException(BackupFailure.WRITE_FAILED, "Encryption failed", e)
        }
        encrypting.use {
            val tar = TarWriter(it)
            for (m in members) {
                tar.add(m.member, m.size, reader.at(m))
                reader.read(m)
            }
            tar.finish()
        }
        return PartInfo(name, counter.count, counter.hex())
    }

    /** Writes the index last: the header, then the encrypted manifest. */
    fun writeIndex(run: RunInfo, parts: List<PartInfo>, entries: List<EntryInfo>, wrap: PassphraseWrap): WrittenBackup {
        val manifest = Manifest(run.runId, run.createdAt, run.appVersion, run.schemaVersion, parts, entries)
        val header = BackupNames.header(wrap)
        val indexName = BackupNames.index(run.runId)
        val counter = CountingDigestOutputStream(folder.create(indexName))
        counter.write(header)
        try {
            aead.newEncryptingStream(counter, header).use { it.write(manifest.toJson().toByteArray(Charsets.UTF_8)) }
        } catch (e: GeneralSecurityException) {
            counter.close()
            throw BackupException(BackupFailure.WRITE_FAILED, "Encryption failed", e)
        }
        return WrittenBackup(indexName, parts.map { it.name } + indexName, parts.sumOf { it.size } + counter.count)
    }
}

/**
 * Reads backups back: their header, their manifest, a full check of every part
 * (its SHA-256, its size, and every stream authenticated to the end), and the
 * entries themselves.
 */
class BackupReader(private val folder: BackupFolder) {
    fun header(indexName: String): PassphraseWrap = folder.open(indexName).use { BackupNames.readHeader(it).second }

    fun manifest(indexName: String, aead: StreamingAead): Manifest =
        folder.open(indexName).use { input ->
            val (header, _) = BackupNames.readHeader(input)
            try {
                val text = aead.newDecryptingStream(input, header).use { it.readBytes() }.toString(Charsets.UTF_8)
                Manifest.fromJson(text)
            } catch (e: GeneralSecurityException) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "The index does not open with this key", e)
            } catch (e: IOException) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "The index is damaged", e)
            } catch (e: org.json.JSONException) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "The manifest is damaged", e)
            }
        }

    /** Reads every part back and checks it against the manifest. Returns the manifest. */
    fun verify(indexName: String, aead: StreamingAead): Manifest {
        val manifest = manifest(indexName, aead)
        val expected = manifest.entries.flatMap { it.members }.groupBy { it.part }
        manifest.parts.forEachIndexed { i, part ->
            val number = i + 1
            val counter = CountingDigestInputStream(folder.open(part.name))
            try {
                counter.use {
                    aead.newDecryptingStream(counter, BackupNames.partAd(manifest.runId, number)).use { plain ->
                        val tar = TarReader(plain)
                        val found = mutableListOf<TarReader.Member>()
                        while (true) found += tar.next() ?: break
                        val wanted = expected[number].orEmpty().map { TarReader.Member(it.member, it.size) }
                        if (found != wanted) throw BackupException(BackupFailure.VERIFY_FAILED, "${part.name} holds the wrong members")
                        // Read to the very end, so the last segment is authenticated too.
                        while (plain.read(ByteArray(8 * 1024)) >= 0) Unit
                    }
                }
            } catch (e: IOException) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "${part.name} is damaged", e)
            } catch (e: GeneralSecurityException) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "${part.name} does not open", e)
            }
            if (counter.count != part.size || counter.hex() != part.sha256) {
                throw BackupException(BackupFailure.VERIFY_FAILED, "${part.name} does not match its checksum")
            }
        }
        return manifest
    }

    /** Copies [entry] out of the backup into [out], piece by piece. */
    fun extract(manifest: Manifest, entry: EntryInfo, aead: StreamingAead, out: OutputStream) {
        for (ref in entry.members) {
            val part = manifest.parts[ref.part - 1]
            folder.open(part.name).use { raw ->
                aead.newDecryptingStream(raw, BackupNames.partAd(manifest.runId, ref.part)).use { plain ->
                    val tar = TarReader(plain)
                    while (true) {
                        val member = tar.next() ?: throw BackupException(BackupFailure.VERIFY_FAILED, "${ref.member} is missing")
                        if (member.name == ref.member) {
                            tar.copyTo(out)
                            break
                        }
                    }
                }
            }
        }
    }
}

/** Counts and hashes (SHA-256) what passes through. */
class CountingDigestOutputStream(out: OutputStream) : FilterOutputStream(out) {
    private val digest = MessageDigest.getInstance("SHA-256")
    var count = 0L
        private set

    override fun write(b: Int) {
        out.write(b)
        digest.update(b.toByte())
        count++
    }

    override fun write(b: ByteArray, off: Int, len: Int) {
        out.write(b, off, len)
        digest.update(b, off, len)
        count += len
    }

    fun hex(): String = digest.digest().joinToString("") { "%02x".format(it) }
}

class CountingDigestInputStream(input: InputStream) : FilterInputStream(input) {
    private val digest = MessageDigest.getInstance("SHA-256")
    var count = 0L
        private set

    override fun read(): Int = super.read().also {
        if (it >= 0) {
            digest.update(it.toByte())
            count++
        }
    }

    override fun read(b: ByteArray, off: Int, len: Int): Int = super.read(b, off, len).also {
        if (it > 0) {
            digest.update(b, off, it)
            count += it
        }
    }

    fun hex(): String = digest.digest().joinToString("") { "%02x".format(it) }
}
