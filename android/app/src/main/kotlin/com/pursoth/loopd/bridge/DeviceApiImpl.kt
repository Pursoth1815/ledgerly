package com.pursoth.loopd.bridge

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.CancellationSignal
import android.os.Process
import android.os.SystemClock
import android.util.Log
import android.view.WindowManager
import com.pursoth.loopd.background.logEvent
import com.pursoth.loopd.icon.FestivalIcons
import kotlinx.coroutines.suspendCancellableCoroutine
import java.time.LocalDate
import kotlin.coroutines.resume

/**
 * Pigeon host implementation of [DeviceApi]: the phone's own fingerprint,
 * face or PIN check, and the private window (no recent-apps preview, no
 * screenshots). [LoopdActivity] hands over the activity with [attach].
 */
class DeviceApiImpl private constructor(private val context: Context) : DeviceApi {
    private var activity: Activity? = null
    private var private = false
    private var bright = false
    private var attachedAt = 0L

    fun attach(activity: Activity?) {
        this.activity = activity
        activity?.let {
            attachedAt = SystemClock.uptimeMillis()
            applyPrivate(it)
            applyBrightness(it)
        }
    }

    override fun todayReady() {
        // From when Android started Loopd, unless a background job had it running long before.
        val from = Process.getStartUptimeMillis().takeIf { attachedAt - it < 5_000 } ?: attachedAt
        context.logEvent(TAG, "today_ready ms=${SystemClock.uptimeMillis() - from}")
    }

    override fun festivalOpening(): String? {
        val intent = activity?.intent
        val fromIcon = intent?.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_LAUNCHER)
        val played = context.getSharedPreferences("opening", Context.MODE_PRIVATE)
        val today = LocalDate.now()
        val festival = FestivalIcons.opening(today, played.getString("day", null), fromIcon) ?: return null
        played.edit().putString("day", today.toString()).apply()
        context.logEvent(TAG, "opening_played festival=$festival")
        return festival
    }

    override fun canCheckOwner(): Boolean =
        context.getSystemService(BiometricManager::class.java)?.canAuthenticate(AUTHENTICATORS) ==
            BiometricManager.BIOMETRIC_SUCCESS

    override suspend fun checkOwner(title: String, subtitle: String): Boolean {
        val host = activity ?: return false
        val ok = OwnerCheck.ask(host, title, subtitle)
        context.logEvent(TAG, "owner_check passed=$ok")
        return ok
    }

    override fun setPrivateWindow(private: Boolean) {
        this.private = private
        activity?.let { applyPrivate(it) }
        Log.i(TAG, "private_window on=$private")
    }

    override fun setFullBrightness(full: Boolean) {
        bright = full
        activity?.let { applyBrightness(it) }
    }

    /** Full brightness for this window only; the phone's setting is untouched. */
    private fun applyBrightness(host: Activity) {
        val attributes = host.window.attributes
        attributes.screenBrightness =
            if (bright) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
            else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
        host.window.attributes = attributes
    }

    private fun applyPrivate(host: Activity) {
        if (private) {
            host.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            host.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        host.setRecentsScreenshotEnabled(!private)
    }

    companion object {
        private const val TAG = "loopd.device"
        const val AUTHENTICATORS = BiometricManager.Authenticators.BIOMETRIC_STRONG or
            BiometricManager.Authenticators.DEVICE_CREDENTIAL

        @Volatile private var instance: DeviceApiImpl? = null

        fun shared(context: Context): DeviceApiImpl =
            instance ?: synchronized(this) {
                instance ?: DeviceApiImpl(context.applicationContext).also { instance = it }
            }
    }
}

/** The phone's fingerprint, face or PIN prompt, shared by App lock and the backup passphrase reset. */
object OwnerCheck {
    suspend fun ask(host: Activity, title: String, subtitle: String): Boolean = suspendCancellableCoroutine { continuation ->
        val prompt = BiometricPrompt.Builder(host)
            .setTitle(title)
            .setSubtitle(subtitle)
            .setAllowedAuthenticators(DeviceApiImpl.AUTHENTICATORS)
            .build()
        val cancel = CancellationSignal()
        continuation.invokeOnCancellation { cancel.cancel() }
        prompt.authenticate(
            cancel,
            host.mainExecutor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    if (continuation.isActive) continuation.resume(true)
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    if (continuation.isActive) continuation.resume(false)
                }
            },
        )
    }
}
