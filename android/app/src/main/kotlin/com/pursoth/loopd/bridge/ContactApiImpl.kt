package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.ContactsContract
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume

/**
 * Pigeon host implementation of [ContactApi].
 *
 * Android's own picker lets Loopd read the one contact that was picked, so it
 * needs no contacts permission. Only the name is read, and nothing is logged.
 */
class ContactApiImpl private constructor(private val context: Context) : ContactApi {
    private var activity: Activity? = null
    private var pending: CancellableContinuation<Uri?>? = null

    fun attach(activity: Activity?) {
        this.activity = activity
    }

    /** Called from the activity's onActivityResult. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_CONTACT) return false
        val waiting = pending ?: return true
        pending = null
        waiting.resume(if (resultCode == Activity.RESULT_OK) data?.data else null)
        return true
    }

    override suspend fun pickName(): String? {
        val host = activity ?: return null
        val contact = suspendCancellableCoroutine<Uri?> { continuation ->
            pending?.resume(null)
            pending = continuation
            continuation.invokeOnCancellation { pending = null }
            try {
                @Suppress("DEPRECATION")
                host.startActivityForResult(
                    Intent(Intent.ACTION_PICK, ContactsContract.Contacts.CONTENT_URI),
                    PICK_CONTACT,
                )
            } catch (_: ActivityNotFoundException) {
                // No contacts app: the name can still be typed.
                pending = null
                continuation.resume(null)
            }
        } ?: return null
        return withContext(Dispatchers.IO) { runCatching { nameOf(contact) }.getOrNull() }
    }

    private fun nameOf(contact: Uri): String? {
        val column = arrayOf(ContactsContract.Contacts.DISPLAY_NAME_PRIMARY)
        return context.contentResolver.query(contact, column, null, null, null)?.use { row ->
            if (row.moveToFirst()) row.getString(0)?.takeIf { it.isNotBlank() } else null
        }
    }

    companion object {
        private const val PICK_CONTACT = 4106

        @Volatile
        private var instance: ContactApiImpl? = null

        fun shared(context: Context): ContactApiImpl = instance ?: synchronized(this) {
            instance ?: ContactApiImpl(context.applicationContext).also { instance = it }
        }
    }
}
