package com.pursoth.loopd.bridge

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import com.pursoth.loopd.notices.NoticeContent
import com.pursoth.loopd.notices.PaymentNotices
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/** Pigeon host implementation of [NoticeApi] (ADR 0008). */
class NoticeApiImpl private constructor(private val context: Context) : NoticeApi {
    private val notices = PaymentNotices(context)

    // Not in the database, which a backup can move to another phone: each
    // phone is asked once. Android's own backup is off (ADR 0011).
    private val asked = context.getSharedPreferences("notices", Context.MODE_PRIVATE)
    private var activity: Activity? = null
    private var pending: (() -> Unit)? = null
    private var opened: String? = null

    fun attach(activity: Activity?) {
        this.activity = activity
        if (activity == null) {
            pending?.invoke()
            pending = null
        }
    }

    /** Keeps what a notification opened Loopd for, until Dart takes it. */
    fun onIntent(intent: Intent?) {
        // Opened again from recent apps, Android repeats the old intent.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        intent.getStringExtra(PaymentNotices.EXTRA_OPEN)?.let { opened = it }
    }

    /** Called by [com.pursoth.loopd.LoopdActivity] with Android's answer. */
    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQUEST_CODE) return false
        // Empty when another question interrupted it: not an answer.
        if (grantResults.isNotEmpty()) {
            val allowed = grantResults.first() == PackageManager.PERMISSION_GRANTED
            asked.edit().putBoolean(KEY_ASKED, true).putBoolean(KEY_ALLOWED_HERE, allowed).apply()
        }
        pending?.invoke()
        pending = null
        return true
    }

    override fun nextSetup(): NoticeSetup = NoticeContent.nextSetup(
        declared = PaymentNotices.isDeclared(context),
        granted = isGranted(),
        enabled = notices.enabled,
        askedPermission = asked.getBoolean(KEY_ASKED, false),
        allowedHere = asked.getBoolean(KEY_ALLOWED_HERE, false),
        explainedLockScreen = asked.getBoolean(KEY_LOCK_SCREEN, false),
    )

    override suspend fun askPermission() {
        val host = activity ?: return
        if (nextSetup() != NoticeSetup.PERMISSION) return
        suspendCancellableCoroutine { continuation ->
            pending?.invoke()
            pending = { if (continuation.isActive) continuation.resume(Unit) }
            continuation.invokeOnCancellation { pending = null }
            host.requestPermissions(arrayOf(PERMISSION), REQUEST_CODE)
        }
    }

    override fun lockScreenExplained() = asked.edit().putBoolean(KEY_LOCK_SCREEN, true).apply()

    override fun openSettings() {
        // So both kinds are listed there before the first notification.
        notices.createChannels()
        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        val host = activity
        if (host != null) {
            host.startActivity(intent)
        } else {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }

    override fun allowed(): Boolean = notices.enabled

    private fun isGranted() = context.checkSelfPermission(PERMISSION) == PackageManager.PERMISSION_GRANTED

    override fun shown(): List<ShownNotice> = notices.shown()

    override fun show(notices: List<PaymentNotice>, onlyIfShown: Boolean) = this.notices.show(notices, onlyIfShown)

    override fun cancel(ids: List<String>) = notices.cancel(ids)

    override fun takeOpened(): String? = opened.also { opened = null }

    companion object {
        private const val PERMISSION = Manifest.permission.POST_NOTIFICATIONS
        private const val REQUEST_CODE = 4418
        private const val KEY_ASKED = "asked"
        private const val KEY_ALLOWED_HERE = "allowed_here"
        private const val KEY_LOCK_SCREEN = "lock_screen_explained"

        @Volatile private var instance: NoticeApiImpl? = null

        fun shared(context: Context): NoticeApiImpl =
            instance ?: synchronized(this) {
                instance ?: NoticeApiImpl(context.applicationContext).also { instance = it }
            }
    }
}
