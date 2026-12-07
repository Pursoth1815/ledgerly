package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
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
import kotlin.coroutines.resume

/**
 * Pigeon host implementation of [FileApi]: ticket PDFs and photos, kept
 * encrypted on the phone (ADR 0010).
 *
 * Android's document picker gives Loopd the one file that was picked, so no
 * storage permission is needed. Logs only failure codes, never names, sizes
 * or contents.
 */
class FileApiImpl private constructor(context: Context) : FileApi {
    private val app = context.applicationContext
    val store = FileStore(
        folder = File(app.filesDir, "files"),
        temp = File(app.cacheDir, "vault_tmp"),
        keys = FileKeys(KeystoreKeyWrapper(MASTER_KEY_ALIAS), File(File(app.noBackupFilesDir, "keys"), "files.keyset")),
    )

    private var activity: Activity? = null
    private var pending: CancellableContinuation<Uri?>? = null

    fun attach(activity: Activity?) {
        this.activity = activity
    }

    /** Called from the activity's onActivityResult. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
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
        return guarded("pick") { withContext(Dispatchers.IO) { store.import(app.contentResolver, picked) }.info() }
    }

    override fun takeSharedFile(): SharedFileInfo? {
        val (file, failure) = SharedFile.take() ?: return null
        return SharedFileInfo(file = file?.info(), failure = failure?.code)
    }

    override suspend fun openFile(id: String, widthPx: Long): List<ByteArray> =
        guarded("open") { withContext(Dispatchers.IO) { store.open(id, widthPx.toInt()) } }

    override suspend fun keepOnly(ids: List<String>) {
        val keep = ids.toSet() + listOfNotNull(SharedFile.pendingId())
        withContext(Dispatchers.IO) { store.keepOnly(keep) }
    }

    private inline fun <T> guarded(step: String, block: () -> T): T =
        try {
            block()
        } catch (e: FileException) {
            Log.w(TAG, "${step}_failed code=${e.failure.code}")
            throw FlutterError(e.failure.code, e.failure.code)
        }

    private fun StoredFile.info() = StoredFileInfo(id = id, kind = kind, pages = pages.toLong(), bytes = bytes)

    companion object {
        private const val TAG = "loopd.files"
        private const val MASTER_KEY_ALIAS = "loopd_master_v1"
        private const val PICK_FILE = 4107

        @Volatile
        private var instance: FileApiImpl? = null

        fun shared(context: Context): FileApiImpl = instance ?: synchronized(this) {
            instance ?: FileApiImpl(context.applicationContext).also { instance = it }
        }
    }
}
