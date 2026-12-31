package com.pursoth.loopd.bridge

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import android.provider.Telephony
import com.pursoth.loopd.background.BackgroundRunLog
import com.pursoth.loopd.background.logEvent
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Pigeon host implementation of [SmsApi] (proposal section 5, ADR 0007).
 *
 * Only the personal build declares the SMS permissions (ADR 0017); in the
 * store build every call reports [SmsAccess.UNAVAILABLE] or reads nothing.
 * Messages from phone numbers are skipped here, so they never reach Dart,
 * and nothing about a message is logged.
 */
class SmsApiImpl private constructor(private val context: Context) : SmsApi {
    private var activity: Activity? = null
    private var pending: ((Boolean) -> Unit)? = null

    fun attach(activity: Activity?) {
        this.activity = activity
        if (activity == null) {
            pending?.invoke(false)
            pending = null
        }
    }

    /** Called by [com.pursoth.loopd.LoopdActivity] with Android's answer. */
    fun onPermissionResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val callback = pending ?: return true
        pending = null
        callback(granted())
        return true
    }

    override fun smsAccess(): SmsAccess = when {
        !declared() -> SmsAccess.UNAVAILABLE
        granted() -> SmsAccess.GRANTED
        else -> SmsAccess.DENIED
    }

    override suspend fun requestSmsAccess(): SmsAccess {
        if (!declared()) return SmsAccess.UNAVAILABLE
        if (granted()) return SmsAccess.GRANTED
        val host = activity ?: return SmsAccess.DENIED
        val ok = suspendCancellableCoroutine { continuation ->
            pending?.invoke(false)
            pending = { result -> if (continuation.isActive) continuation.resume(result) }
            continuation.invokeOnCancellation { pending = null }
            host.requestPermissions(PERMISSIONS, REQUEST_CODE)
        }
        context.logEvent(TAG, "sms_access granted=$ok", BackgroundRunLog.SMS)
        return if (ok) SmsAccess.GRANTED else SmsAccess.DENIED
    }

    override fun openAppInfo() {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
        val host = activity
        if (host != null) {
            host.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    override fun countInbox(sinceMillis: Long): Long {
        if (smsAccess() != SmsAccess.GRANTED) return 0
        var count = 0L
        context.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS),
            "${Telephony.Sms.DATE} > ?",
            arrayOf(sinceMillis.toString()),
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                if (isBusiness(cursor.getString(0))) count++
            }
        }
        return count
    }

    override fun readInbox(sinceMillis: Long, afterId: Long, limit: Long): List<InboxSms> {
        if (smsAccess() != SmsAccess.GRANTED || limit <= 0) return emptyList()
        val found = ArrayList<InboxSms>()
        context.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms._ID, Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
            "${Telephony.Sms.DATE} > ? OR (${Telephony.Sms.DATE} = ? AND ${Telephony.Sms._ID} > ?)",
            arrayOf(sinceMillis.toString(), sinceMillis.toString(), afterId.toString()),
            "${Telephony.Sms.DATE} ASC, ${Telephony.Sms._ID} ASC",
        )?.use { cursor ->
            while (cursor.moveToNext() && found.size < limit) {
                val address = cursor.getString(1)
                if (!isBusiness(address)) continue
                found += InboxSms(
                    id = cursor.getLong(0),
                    address = address,
                    body = cursor.getString(2) ?: "",
                    receivedAt = cursor.getLong(3),
                )
            }
        }
        return found
    }

    private fun declared(): Boolean = runCatching {
        context.packageManager
            .getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong()))
            .requestedPermissions
            ?.contains(Manifest.permission.READ_SMS) == true
    }.getOrDefault(false)

    private fun granted(): Boolean = PERMISSIONS.all { context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }

    companion object {
        private const val TAG = "loopd.sms"
        private const val REQUEST_CODE = 4417
        private val PERMISSIONS = arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS)

        /** A business sender has letters in it, such as `AD-HDFCBK-S`; a phone number has none. */
        fun isBusiness(address: String?): Boolean = address != null && address.any { it.isLetter() }

        @Volatile private var instance: SmsApiImpl? = null

        fun shared(context: Context): SmsApiImpl =
            instance ?: synchronized(this) {
                instance ?: SmsApiImpl(context.applicationContext).also { instance = it }
            }
    }
}
