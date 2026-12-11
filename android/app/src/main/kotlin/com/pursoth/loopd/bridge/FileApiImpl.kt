package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Log
import androidx.core.content.FileProvider
import com.pursoth.loopd.files.FileException
import com.pursoth.loopd.files.FileKeys
import com.pursoth.loopd.files.FileStore
import com.pursoth.loopd.files.StoredFile
import com.pursoth.loopd.security.KeystoreKeyWrapper
import com.pursoth.loopd.share.SharedFile
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileInputStream
import kotlin.coroutines.resume

/**
 * Pigeon host implementation of [FileApi]: ticket and Vault PDFs and photos,
 * kept encrypted on the phone (ADR 0010).
 *
 * Android's document picker gives Loopd the one file that was picked, so no
 * storage permission is needed. A Vault photo is taken by the phone's own
 * camera app, which writes it through a private link to one file in
 * `cache/camera`, so no camera permission is needed either; Loopd encrypts
 * it and deletes the plain file at once. Logs only failure codes, never
 * names, sizes or contents.
 */
class FileApiImpl private constructor(context: Context) : FileApi {
    private val app = context.applicationContext
    val store = FileStore(
        folder = File(app.filesDir, "files"),
        temp = File(app.cacheDir, "vault_tmp"),
        keys = FileKeys(KeystoreKeyWrapper(MASTER_KEY_ALIAS), File(File(app.noBackupFilesDir, "keys"), "files.keyset")),
    )

    private val camera = File(app.cacheDir, "camera")

    private var activity: Activity? = null
    private var pending: CancellableContinuation<Uri?>? = null
    private var pendingPhoto: CancellableContinuation<Boolean>? = null

    fun attach(activity: Activity?) {
        this.activity = activity
    }

    /** Called from the activity's onActivityResult. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == TAKE_PHOTO) {
            val waiting = pendingPhoto ?: return true
            pendingPhoto = null
            waiting.resume(resultCode == Activity.RESULT_OK)
            return true
        }
        if (requestCode != PICK_FILE) return false
        val waiting = pending ?: return true
        pending = null
        waiting.resume(if (resultCode == Activity.RESULT_OK) data?.data else null)
        return true
    }

    /** Encrypts a shared file for [SharedFile], from the share screen. */
    fun importShared(uri: Uri) {
        try {
            SharedFile.keep(store.import(app.contentResolver, uri))
        } catch (e: FileException) {
            Log.w(TAG, "share_failed code=${e.failure.code}")
            SharedFile.fail(e.failure)
        }
    }

    override suspend fun pickTicketFile(): StoredFileInfo? {
        val host = activity ?: return null
        val picked = suspendCancellableCoroutine<Uri?> { continuation ->
            pending?.resume(null)
            pending = continuation
            continuation.invokeOnCancellation { pending = null }
            try {
                @Suppress("DEPRECATION")
                host.startActivityForResult(
                    Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("*/*")
                        .putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/pdf", "image/*")),
                    PICK_FILE,
                )
            } catch (_: ActivityNotFoundException) {
                pending = null
                continuation.resume(null)
            }
        } ?: return null
        return guarded("pick") {
            withContext(Dispatchers.IO) { store.import(app.contentResolver, picked).info(name = displayName(picked)) }
        }
    }

    /** The picked file's own name, for the Vault's Name box; null when the picker has none. */
    private fun displayName(uri: Uri): String? =
        try {
            app.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { row ->
                if (row.moveToFirst() && !row.isNull(0)) row.getString(0) else null
            }
        } catch (_: Exception) {
            null
        }

    override suspend fun takePhoto(): StoredFileInfo? {
        val host = activity ?: return null
        val photo = withContext(Dispatchers.IO) {
            clearCamera()
            if (!camera.exists() && !camera.mkdirs()) return@withContext null
            File(camera, "photo.jpg").also { it.createNewFile() }
        } ?: return null
        try {
            val link = FileProvider.getUriForFile(app, "${app.packageName}.files", photo)
            val taken = suspendCancellableCoroutine<Boolean> { continuation ->
                pendingPhoto?.resume(false)
                pendingPhoto = continuation
                continuation.invokeOnCancellation { pendingPhoto = null }
                try {
                    @Suppress("DEPRECATION")
                    host.startActivityForResult(
                        Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                            putExtra(MediaStore.EXTRA_OUTPUT, link)
                            clipData = ClipData.newRawUri("", link)
                            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        },
                        TAKE_PHOTO,
                    )
                } catch (_: ActivityNotFoundException) {
                    pendingPhoto = null
                    continuation.resume(false)
                }
            }
            app.revokeUriPermission(link, Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            if (!taken || photo.length() == 0L) return null
            return guarded("photo") {
                withContext(Dispatchers.IO) { FileInputStream(photo).use { store.store(it, FileStore.IMAGE) } }.info()
            }
        } finally {
            withContext(Dispatchers.IO) { clearCamera() }
        }
    }

    private fun clearCamera() {
        camera.listFiles()?.forEach { it.delete() }
    }

    override fun takeSharedFile(): SharedFileInfo? {
        val (file, failure) = SharedFile.take() ?: return null
        return SharedFileInfo(file = file?.info(), failure = failure?.code)
    }

    override suspend fun openFile(id: String, widthPx: Long): List<ByteArray> =
        guarded("open") { withContext(Dispatchers.IO) { store.open(id, widthPx.toInt()) } }

    override suspend fun keepOnly(ids: List<String>) {
        val keep = ids.toSet() + listOfNotNull(SharedFile.pendingId())
        withContext(Dispatchers.IO) {
            store.keepOnly(keep)
            // A photo left by a camera that never came back.
            if (pendingPhoto == null) clearCamera()
        }
    }

    private inline fun <T> guarded(step: String, block: () -> T): T =
        try {
            block()
        } catch (e: FileException) {
            Log.w(TAG, "${step}_failed code=${e.failure.code}")
            throw FlutterError(e.failure.code, e.failure.code)
        }

    private fun StoredFile.info(name: String? = null) =
        StoredFileInfo(id = id, kind = kind, pages = pages.toLong(), bytes = bytes, name = name)

    companion object {
        private const val TAG = "loopd.files"
        private const val MASTER_KEY_ALIAS = "loopd_master_v1"
        private const val PICK_FILE = 4107
        private const val TAKE_PHOTO = 4108

        @Volatile
        private var instance: FileApiImpl? = null

        fun shared(context: Context): FileApiImpl = instance ?: synchronized(this) {
            instance ?: FileApiImpl(context.applicationContext).also { instance = it }
        }
    }
}
