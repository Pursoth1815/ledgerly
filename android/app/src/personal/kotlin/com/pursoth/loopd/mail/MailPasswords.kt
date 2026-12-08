package com.pursoth.loopd.mail

import com.pursoth.loopd.security.KeyWrapper
import java.io.File
import java.io.IOException
import java.security.GeneralSecurityException
import java.security.MessageDigest

/**
 * The Gmail app passwords, one per address (ADR 0019), each encrypted by
 * [wrapper] (an Android Keystore key) in [dir], which Android never backs
 * up. A password is never written unencrypted, never logged and never sent
 * back to Dart. After a restore or on a new phone there is none, and the
 * mailbox asks for it again.
 */
class MailPasswords(private val wrapper: KeyWrapper, private val dir: File) {
    @Synchronized
    @Throws(GeneralSecurityException::class, IOException::class)
    fun save(address: String, password: String) {
        wrapper.ensureKey()
        val blob = wrapper.wrap(password.toByteArray(Charsets.UTF_8), aad(address))
        if (!dir.isDirectory && !dir.mkdirs()) throw IOException("cannot create the folder")
        val file = fileOf(address)
        val temp = File(dir, file.name + ".tmp")
        temp.writeBytes(blob)
        if (!temp.renameTo(file)) {
            temp.delete()
            throw IOException("cannot save")
        }
    }

    /** The password, or null when none is kept or it can no longer be read. */
    @Synchronized
    fun load(address: String): String? {
        val file = fileOf(address)
        if (!file.isFile) return null
        return try {
            String(wrapper.unwrap(file.readBytes(), aad(address)), Charsets.UTF_8)
        } catch (_: GeneralSecurityException) {
            null
        } catch (_: IOException) {
            null
        }
    }

    @Synchronized
    fun has(address: String): Boolean = fileOf(address).isFile

    @Synchronized
    fun forget(address: String) {
        fileOf(address).delete()
    }

    /** Named by a hash, so the folder shows no address. */
    private fun fileOf(address: String): File {
        val digest = MessageDigest.getInstance("SHA-256").digest(key(address).toByteArray(Charsets.UTF_8))
        return File(dir, digest.joinToString("") { "%02x".format(it) } + ".pw")
    }

    private fun aad(address: String) = "loopd-mail-password:${key(address)}".toByteArray(Charsets.UTF_8)

    private fun key(address: String) = address.trim().lowercase()
}
