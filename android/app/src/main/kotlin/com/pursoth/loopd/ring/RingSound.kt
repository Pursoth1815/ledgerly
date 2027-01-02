package com.pursoth.loopd.ring

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.VibratorManager
import android.provider.Settings

/**
 * The alarm's sound while its screen is open. Android plays one notification
 * sound at a time, so a message from another app silenced the alarm when its
 * notification played it (owner, 2 Jan 2027). On the alarm volume, like a clock.
 */
internal object RingSound {
    private val alarm = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()

    /** Music waits while it rings, and goes on after it. */
    private val focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).setAudioAttributes(alarm)
        .setOnAudioFocusChangeListener { }.build()
    private var tone: Ringtone? = null

    var playing = false
        private set

    /** Told once when it ends with the alarm screen gone. */
    var onEnd: (() -> Unit)? = null

    fun start(context: Context) {
        if (playing) return
        playing = true
        val app = context.applicationContext
        app.getSystemService(VibratorManager::class.java).defaultVibrator.vibrate(
            VibrationEffect.createWaveform(longArrayOf(0, 600, 400), 0),
            VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM),
        )
        val audio = app.getSystemService(AudioManager::class.java)
        // Not into the ear during a call: it only vibrates then.
        if (audio.mode != AudioManager.MODE_NORMAL) return
        audio.requestAudioFocus(focus)
        tone = RingtoneManager.getRingtone(app, Settings.System.DEFAULT_ALARM_ALERT_URI)?.apply {
            audioAttributes = alarm
            isLooping = true
            play()
        }
    }

    fun stop(context: Context) {
        if (!playing) return
        playing = false
        tone?.stop()
        tone = null
        val app = context.applicationContext
        app.getSystemService(VibratorManager::class.java).defaultVibrator.cancel()
        app.getSystemService(AudioManager::class.java).abandonAudioFocusRequest(focus)
        onEnd?.invoke()
        onEnd = null
    }
}
