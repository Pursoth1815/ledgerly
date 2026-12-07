package com.pursoth.loopd.files

import com.google.crypto.tink.Aead
import com.google.crypto.tink.KeysetHandle
import com.google.crypto.tink.StreamingAead
import com.google.crypto.tink.TinkProtoKeysetFormat
import com.pursoth.loopd.backup.BackupKeys
import com.pursoth.loopd.security.KeyWrapper
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.security.GeneralSecurityException

/**
 * The key for files kept on the phone, such as ticket PDFs (ADR 0009, 0010):
 * a Tink streaming keyset (AES-256-GCM-HKDF, 256 KiB segments), made on first
 * use and stored only encrypted under the Keystore master key, in
 * app-private storage Android never backs up.
 *
 * When the stored keyset exists but cannot be opened, this fails: it never
 * makes a replacement, which would leave every file unreadable without saying
 * so.
 */
class FileKeys(private val wrapper: KeyWrapper, private val keysetFile: File) {
    @Volatile private var cached: StreamingAead? = null

    @Synchronized
    fun streamingAead(): StreamingAead {
        cached?.let { return it }
        BackupKeys.PARAMETERS // registers the streaming key type
        val handle = keystore { if (keysetFile.exists()) load() else create() }
        return handle.getPrimitive(StreamingAead::class.java).also { cached = it }
    }

    private fun load(): KeysetHandle {
        val blob = keysetFile.readBytes()
        if (blob.isEmpty() || blob[0] != FORMAT_V1) throw FileException(FileFailure.KEYSTORE_UNAVAILABLE, "Unknown file key format")
        return TinkProtoKeysetFormat.parseEncryptedKeyset(blob.copyOfRange(1, blob.size), keystoreAead(), AD)
    }

    private fun create(): KeysetHandle {
        wrapper.ensureKey()
        val handle = KeysetHandle.generateNew(BackupKeys.PARAMETERS)
        val sealed = TinkProtoKeysetFormat.serializeEncryptedKeyset(handle, keystoreAead(), AD)
        // Prove it opens before it is stored.
        TinkProtoKeysetFormat.parseEncryptedKeyset(sealed, keystoreAead(), AD)
        writeAtomically(byteArrayOf(FORMAT_V1) + sealed)
        return handle
    }

    private fun keystoreAead(): Aead = object : Aead {
        override fun encrypt(plaintext: ByteArray, associatedData: ByteArray?): ByteArray =
            wrapper.wrap(plaintext, associatedData ?: ByteArray(0))

        override fun decrypt(ciphertext: ByteArray, associatedData: ByteArray?): ByteArray =
            wrapper.unwrap(ciphertext, associatedData ?: ByteArray(0))
    }

    private fun writeAtomically(bytes: ByteArray) {
        try {
            val dir = keysetFile.parentFile ?: throw IOException("No folder")
            if (!dir.exists() && !dir.mkdirs()) throw IOException("Cannot create the key folder")
            val temp = File(dir, keysetFile.name + ".tmp")
            FileOutputStream(temp).use { out ->
                out.write(bytes)
                out.fd.sync()
            }
            if (!temp.renameTo(keysetFile)) throw IOException("Cannot move the file key into place")
        } catch (e: IOException) {
            throw FileException(FileFailure.KEYSTORE_UNAVAILABLE, "The file key cannot be stored", e)
        }
    }

    private inline fun <T> keystore(block: () -> T): T =
        try {
            block()
        } catch (e: GeneralSecurityException) {
            throw FileException(FileFailure.KEYSTORE_UNAVAILABLE, "The Keystore failed", e)
        } catch (e: java.security.ProviderException) {
            throw FileException(FileFailure.KEYSTORE_UNAVAILABLE, "The Keystore failed", e)
        }

    companion object {
        const val FORMAT_V1: Byte = 1
        private val AD = "loopd/file-key/local/v1".toByteArray(Charsets.UTF_8)
    }
}
