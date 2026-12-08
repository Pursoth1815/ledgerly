package com.pursoth.loopd.files

import android.content.ContentResolver
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.security.GeneralSecurityException
import java.security.SecureRandom

/** Why a file could not be kept or opened. The codes are part of the Pigeon contract. */
enum class FileFailure(val code: String) {
    UNSUPPORTED("unsupported"),
    TOO_BIG("too_big"),
    UNREADABLE("unreadable"),
    MISSING("missing"),
    KEYSTORE_UNAVAILABLE("keystore_unavailable"),
}

class FileException(val failure: FileFailure, message: String, cause: Throwable? = null) : Exception(message, cause)

/** A file as stored: [kind] is pdf or image. */
data class StoredFile(val id: String, val kind: String, val pages: Int, val bytes: Long)

/**
 * Ticket PDFs and photos, encrypted on the phone (ADR 0010).
 *
 * Each file is encrypted with Tink streaming, its id bound in as associated
 * data, written to `<id>.part` and renamed to `<id>.bin`. Android's PDF
 * renderer needs a plain file, so a PDF is decrypted to `cache/vault_tmp/`
 * only while its pages are drawn, and that copy is deleted straight after;
 * the folder is also emptied at every start. Nothing here is logged.
 */
class FileStore(
    private val folder: File,
    private val temp: File,
    private val keys: FileKeys,
    private val random: SecureRandom = SecureRandom(),
) {
    /** Files written since this process started are never swept. */
    private val startedAt = System.currentTimeMillis()

    /** Encrypts what [uri] points at, read through [resolver]. */
    fun import(resolver: ContentResolver, uri: Uri): StoredFile {
        val kind = kindOf(resolver.getType(uri) ?: nameOf(resolver, uri))
        val opened = try {
            resolver.openInputStream(uri)
        } catch (e: Exception) {
            throw FileException(FileFailure.UNREADABLE, "The file cannot be read", e)
        } ?: throw FileException(FileFailure.UNREADABLE, "The file cannot be read")
        return opened.use { store(it, kind) }
    }

    /** Encrypts [input], a file of [kind]. */
    fun store(input: InputStream, kind: String): StoredFile {
        val id = ByteArray(16).also(random::nextBytes).joinToString("") { "%02x".format(it) }
        val plain = tempFile()
        try {
            val bytes = copyLimited(input, plain)
            val pages = if (kind == PDF) pageCount(plain) else 1
            encrypt(plain, id)
            return StoredFile(id, kind, pages, bytes)
        } finally {
            plain.delete()
        }
    }

    /** The pages of a PDF as PNG images [widthPx] wide, or a photo's bytes. */
    fun open(id: String, widthPx: Int): List<ByteArray> {
        val source = fileOf(id)
        if (!source.exists()) throw FileException(FileFailure.MISSING, "The file is not on this phone")
        val plain = tempFile()
        try {
            decrypt(id, source, plain)
            if (!isPdf(plain)) return listOf(plain.readBytes())
            return renderPages(plain, widthPx.coerceIn(MIN_WIDTH, MAX_WIDTH))
        } finally {
            plain.delete()
        }
    }

    /** Whether [id] is stored on this phone. */
    fun has(id: String): Boolean = runCatching { fileOf(id).exists() }.getOrDefault(false)

    /**
     * How many plain bytes [id] holds, read through once: a backup needs the
     * size before it seals the file in (ADR 0011).
     */
    fun plainSize(id: String): Long = openPlain(id).use { input ->
        var total = 0L
        val buffer = ByteArray(BUFFER)
        while (true) {
            val read = input.read(buffer)
            if (read < 0) break
            total += read
        }
        total
    }

    /**
     * [id] decrypted as it is read, for a backup, which seals it straight
     * into its own encryption: no plain copy is written. A damaged file fails
     * as it is read, with an IOException.
     */
    fun openPlain(id: String): InputStream {
        val source = fileOf(id)
        if (!source.exists()) throw FileException(FileFailure.MISSING, "The file is not on this phone")
        return try {
            keys.streamingAead().newDecryptingStream(FileInputStream(source), associatedData(id))
        } catch (e: GeneralSecurityException) {
            throw FileException(FileFailure.UNREADABLE, "The file cannot be decrypted", e)
        }
    }

    /**
     * A file from a backup, read from [input] as plain bytes and encrypted
     * with this phone's key under the same [id], so the restored tickets find
     * it. Replaces a file of that id. No plain copy is written.
     */
    fun restore(id: String, input: InputStream) {
        val target = fileOf(id)
        if (!folder.exists() && !folder.mkdirs()) throw FileException(FileFailure.UNREADABLE, "No room for the file")
        val part = File(folder, "$id.part")
        try {
            keys.streamingAead().newEncryptingStream(FileOutputStream(part), associatedData(id)).use { out ->
                input.copyTo(out, BUFFER)
            }
            // A rename replaces the old file in one step.
            if (!part.renameTo(target)) throw IOException("Cannot move the file into place")
        } catch (e: GeneralSecurityException) {
            part.delete()
            throw FileException(FileFailure.KEYSTORE_UNAVAILABLE, "The file cannot be encrypted", e)
        } catch (e: IOException) {
            part.delete()
            throw FileException(FileFailure.UNREADABLE, "The file cannot be restored", e)
        }
    }

    /**
     * Deletes every stored file but [ids], and every temporary copy. A file
     * written since Loopd started is kept: it may be attached to a sheet that
     * is not saved yet.
     */
    fun keepOnly(ids: Set<String>) {
        folder.listFiles()?.forEach { file ->
            if (file.name.substringBefore('.') !in ids && file.lastModified() < startedAt) file.delete()
        }
        clearTemp()
    }

    fun clearTemp() {
        temp.listFiles()?.forEach { it.delete() }
    }

    private fun fileOf(id: String): File {
        if (!ID.matches(id)) throw FileException(FileFailure.MISSING, "Not a file id")
        return File(folder, "$id.bin")
    }

    private fun tempFile(): File {
        if (!temp.exists() && !temp.mkdirs()) throw FileException(FileFailure.UNREADABLE, "No room for a temporary copy")
        return File(temp, ByteArray(12).also(random::nextBytes).joinToString("") { "%02x".format(it) })
    }

    private fun copyLimited(input: InputStream, target: File): Long {
        var total = 0L
        FileOutputStream(target).use { out ->
            val buffer = ByteArray(BUFFER)
            while (true) {
                val read = try {
                    input.read(buffer)
                } catch (e: IOException) {
                    throw FileException(FileFailure.UNREADABLE, "The file cannot be read", e)
                }
                if (read < 0) break
                total += read
                if (total > MAX_BYTES) throw FileException(FileFailure.TOO_BIG, "The file is too big")
                out.write(buffer, 0, read)
            }
        }
        if (total == 0L) throw FileException(FileFailure.UNREADABLE, "The file is empty")
        return total
    }

    private fun pageCount(plain: File): Int =
        try {
            ParcelFileDescriptor.open(plain, ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                PdfRenderer(fd).use { it.pageCount }
            }
        } catch (e: Exception) {
            // Damaged, or protected by a password.
            throw FileException(FileFailure.UNREADABLE, "The PDF cannot be opened", e)
        }

    private fun renderPages(plain: File, width: Int): List<ByteArray> =
        try {
            ParcelFileDescriptor.open(plain, ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                PdfRenderer(fd).use { renderer ->
                    (0 until minOf(renderer.pageCount, MAX_PAGES)).map { index ->
                        renderer.openPage(index).use { page ->
                            val height = (width.toLong() * page.height / page.width).toInt().coerceIn(1, width * 3)
                            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                            try {
                                bitmap.eraseColor(Color.WHITE)
                                page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                ByteArrayOutputStream().use { png ->
                                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, png)
                                    png.toByteArray()
                                }
                            } finally {
                                bitmap.recycle()
                            }
                        }
                    }
                }
            }
        } catch (e: FileException) {
            throw e
        } catch (e: Exception) {
            throw FileException(FileFailure.UNREADABLE, "The PDF cannot be opened", e)
        }

    private fun encrypt(plain: File, id: String) {
        if (!folder.exists() && !folder.mkdirs()) throw FileException(FileFailure.UNREADABLE, "No room for the file")
        val part = File(folder, "$id.part")
        try {
            keys.streamingAead().newEncryptingStream(FileOutputStream(part), associatedData(id)).use { out ->
                FileInputStream(plain).use { it.copyTo(out, BUFFER) }
            }
            if (!part.renameTo(fileOf(id))) throw IOException("Cannot move the file into place")
        } catch (e: GeneralSecurityException) {
            part.delete()
            throw FileException(FileFailure.KEYSTORE_UNAVAILABLE, "The file cannot be encrypted", e)
        } catch (e: IOException) {
            part.delete()
            throw FileException(FileFailure.UNREADABLE, "The file cannot be stored", e)
        }
    }

    private fun decrypt(id: String, source: File, target: File) {
        try {
            keys.streamingAead().newDecryptingStream(FileInputStream(source), associatedData(id)).use { input ->
                FileOutputStream(target).use { input.copyTo(it, BUFFER) }
            }
        } catch (e: GeneralSecurityException) {
            throw FileException(FileFailure.UNREADABLE, "The file cannot be decrypted", e)
        } catch (e: IOException) {
            throw FileException(FileFailure.UNREADABLE, "The file cannot be decrypted", e)
        }
    }

    private fun isPdf(file: File): Boolean = FileInputStream(file).use { input ->
        val head = ByteArray(5)
        input.read(head) == 5 && String(head, Charsets.US_ASCII) == "%PDF-"
    }

    private fun nameOf(resolver: ContentResolver, uri: Uri): String? =
        runCatching {
            resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { row ->
                if (row.moveToFirst()) row.getString(0) else null
            }
        }.getOrNull()

    companion object {
        const val PDF = "pdf"
        const val IMAGE = "image"

        /** Bigger than any ticket; keeps memory and storage in check. */
        const val MAX_BYTES = 20L * 1024 * 1024
        private const val MAX_PAGES = 20
        private const val MIN_WIDTH = 320
        private const val MAX_WIDTH = 2400
        private const val BUFFER = 64 * 1024
        private val ID = Regex("^[0-9a-f]{32}$")

        fun associatedData(id: String): ByteArray = "loopd/file/v1:$id".toByteArray(Charsets.UTF_8)

        /** pdf or image, from a MIME type or, failing that, a file name. */
        fun kindOf(typeOrName: String?): String {
            val value = typeOrName?.lowercase() ?: throw FileException(FileFailure.UNSUPPORTED, "No file type")
            return when {
                value == "application/pdf" || value.endsWith(".pdf") -> PDF
                value.startsWith("image/") || Regex("\\.(jpe?g|png|webp|heic)$").containsMatchIn(value) -> IMAGE
                else -> throw FileException(FileFailure.UNSUPPORTED, "Not a PDF or a photo")
            }
        }
    }
}
