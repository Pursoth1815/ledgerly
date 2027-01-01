package com.pursoth.loopd.bridge

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognitionService
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import com.pursoth.loopd.background.logEvent
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import java.io.IOException
import java.io.OutputStream
import java.util.concurrent.ConcurrentLinkedQueue
import kotlin.concurrent.thread
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * Pigeon host implementation of [VoiceApi]: Loopd listens itself, through the
 * phone's speech app (Google's), which turns speech into words online.
 *
 * That app closes the microphone at every short pause, and what is said while
 * it opens again is lost (owner's Tecno, 1 Jan 2027). So Loopd keeps the
 * microphone open itself ([Ear]) and hands the sound on as one long session,
 * until the owner has stopped talking or taps Stop. Only the language is sent
 * besides the voice; the sound is never kept and what was heard is never
 * logged.
 */
class VoiceApiImpl private constructor(private val context: Context) : VoiceApi {
    private var activity: Activity? = null
    private var words: VoiceWordsApi? = null
    private var asked: (() -> Unit)? = null
    private var session: Session? = null
    private val screen = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    fun attach(activity: Activity?, messenger: BinaryMessenger? = null) {
        this.activity = activity
        words = messenger?.let { VoiceWordsApi(it) }
        if (activity == null) {
            answered()
            session?.cancel()
        }
    }

    /** Called by [com.pursoth.loopd.LoopdActivity] with Android's answer. */
    fun onPermissionResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        answered()
        return true
    }

    override suspend fun listen(language: String): List<String> {
        if (!SpeechRecognizer.isRecognitionAvailable(context)) {
            throw FlutterError("no_speech_app", "No app on this phone turns speech into text")
        }
        if (!granted()) ask()
        if (!granted()) throw FlutterError("mic_blocked", "The microphone is not allowed")
        session?.cancel()
        return suspendCancellableCoroutine { continuation ->
            val started = Session(language, continuation)
            session = started
            continuation.invokeOnCancellation { started.cancel() }
            started.start()
        }
    }

    override fun stop() {
        session?.stop("stop")
    }

    override fun cancel() {
        session?.cancel()
    }

    /** The screen may be gone by now; listening does not depend on it. */
    private fun tell(say: suspend (VoiceWordsApi) -> Unit) {
        val to = words ?: return
        screen.launch {
            try {
                say(to)
            } catch (_: FlutterError) {
            }
        }
    }

    private suspend fun ask() {
        val host = activity ?: return
        suspendCancellableCoroutine { continuation ->
            answered()
            asked = { if (continuation.isActive) continuation.resume(Unit) }
            continuation.invokeOnCancellation { asked = null }
            host.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST_CODE)
        }
    }

    private fun answered() {
        val waiting = asked
        asked = null
        waiting?.invoke()
    }

    private fun granted() =
        context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED

    /** Google's speech app, which takes the sound from Loopd; the phone's own choice where it is missing. */
    private fun speechApp(): ComponentName? {
        // shortcut: another speech app may ignore Loopd's sound and hear nothing, check when a friend's phone has one.
        val apps = context.packageManager.queryIntentServices(Intent(RecognitionService.SERVICE_INTERFACE), 0)
        return apps.map { it.serviceInfo }.firstOrNull { it.packageName == GOOGLE_SPEECH }
            ?.let { ComponentName(it.packageName, it.name) }
    }

    /** One time of listening, over as many starts of the speech app as it takes. */
    private inner class Session(
        private val language: String,
        private val continuation: CancellableContinuation<List<String>>,
    ) : RecognitionListener {
        private val main = Handler(Looper.getMainLooper())
        private val joined = JoinedSpeech()
        private val startedAt = SystemClock.elapsedRealtime()
        private val recognizer = SpeechRecognizer.createSpeechRecognizer(context, speechApp())
        private val ear = Ear()

        /** The end of the pipe the speech app reads; it has its own copy once it is ready. */
        private var handed: ParcelFileDescriptor? = null
        private var speaking = true
        private var starts = 0
        private var stopping = false
        private var over = false
        private val quiet = Runnable { stop("quiet") }
        private val finish = Runnable { done(joined.readings) }
        private val again = Runnable { begin() }

        fun start() {
            recognizer.setRecognitionListener(this)
            if (!ear.open()) return fail("failed")
            waitForWords(FIRST_WORDS_MILLIS)
            begin()
        }

        private fun begin() {
            if (over || stopping) return
            starts++
            val (from, to) = ParcelFileDescriptor.createPipe()
            handed?.close()
            handed = from
            ear.speakInto(to)
            recognizer.startListening(
                Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                    .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    .putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
                    .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, READINGS)
                    .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, from)
                    .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
                    .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING, AudioFormat.ENCODING_PCM_16BIT)
                    .putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, Ear.RATE)
                    // One session until the sound ends, however many pauses it has.
                    .putExtra(RecognizerIntent.EXTRA_SEGMENTED_SESSION, RecognizerIntent.EXTRA_AUDIO_SOURCE),
            )
        }

        private fun waitForWords(millis: Long) {
            main.removeCallbacks(quiet)
            main.postDelayed(quiet, millis)
        }

        /** Asks for the last words, and ends soon even when none come. */
        fun stop(why: String) {
            if (over || stopping) return
            stopping = true
            log("stopping why=$why")
            main.removeCallbacks(quiet)
            main.removeCallbacks(again)
            // The end of the sound is the end of the session.
            ear.close()
            main.postDelayed(finish, LAST_WORDS_MILLIS)
        }

        fun cancel() = done(emptyList())

        private fun done(readings: List<String>) {
            if (over) return
            over = true
            close()
            log("listened starts=$starts heard=${readings.isNotEmpty()}")
            if (continuation.isActive) continuation.resume(readings)
        }

        private fun close() {
            main.removeCallbacksAndMessages(null)
            ear.close()
            handed?.close()
            recognizer.destroy()
            if (session === this) session = null
        }

        private fun fail(code: String) {
            if (over) return
            over = true
            close()
            log("failed code=$code starts=$starts")
            if (continuation.isActive) continuation.resumeWithException(FlutterError(code, "Listening failed"))
        }

        private fun wordsOf(results: Bundle?): List<String> =
            results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION).orEmpty()

        override fun onPartialResults(partialResults: Bundle?) {
            if (over || !joined.partial(wordsOf(partialResults).firstOrNull().orEmpty())) return
            newWords()
        }

        override fun onSegmentResults(segmentResults: Bundle) {
            if (!over && joined.settle(wordsOf(segmentResults))) newWords()
        }

        override fun onEndOfSegmentedSession() {
            if (!over) nextOrDone()
        }

        /** A speech app that knows no long session gives each part here. */
        override fun onResults(results: Bundle?) {
            if (over) return
            if (joined.settle(wordsOf(results))) newWords()
            nextOrDone()
        }

        private fun newWords() {
            // Words also come just after the end of speech.
            if (!stopping) waitForWords(if (speaking) QUIET_MILLIS else AFTER_SPEECH_MILLIS)
            tell { it.onWords(joined.text) }
        }

        override fun onError(error: Int) {
            if (over) return
            // The words so far stay, also when this start heard nothing more.
            joined.settle(emptyList())
            when (error) {
                SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> nextOrDone()
                // The last one is the listening before this one still closing, as when the
                // language is switched (owner's phone, 1 Jan 2027). It is not the internet.
                SpeechRecognizer.ERROR_RECOGNIZER_BUSY, SpeechRecognizer.ERROR_CLIENT,
                SpeechRecognizer.ERROR_TOO_MANY_REQUESTS, SpeechRecognizer.ERROR_SERVER_DISCONNECTED,
                ->
                    if (stopping || starts > MAX_STARTS) done(joined.readings) else main.postDelayed(again, BUSY_MILLIS)
                else -> {
                    log("error=$error starts=$starts")
                    if (joined.text.isNotBlank()) {
                        done(joined.readings)
                    } else {
                        fail(
                            when (error) {
                                SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT,
                                SpeechRecognizer.ERROR_SERVER,
                                -> "no_internet"
                                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "mic_blocked"
                                else -> "failed"
                            },
                        )
                    }
                }
            }
        }

        private fun nextOrDone() {
            if (stopping || starts > MAX_STARTS) done(joined.readings) else main.post(again)
        }

        override fun onRmsChanged(rmsdB: Float) {
            // About -2 to 10 dB; the screen wants 0 to 1.
            if (!over) tell { it.onLevel(((rmsdB + 2) / 12).coerceIn(0f, 1f).toDouble()) }
        }

        override fun onReadyForSpeech(params: Bundle?) {
            // It may be ready after all, just after an error.
            main.removeCallbacks(again)
            handed?.close()
            handed = null
            log("ready starts=$starts")
        }

        override fun onBeginningOfSpeech() {
            speaking = true
            if (!over && !stopping) waitForWords(QUIET_MILLIS)
        }

        override fun onEndOfSpeech() {
            speaking = false
            log("pause starts=$starts")
            if (!over && !stopping && joined.text.isNotBlank()) waitForWords(AFTER_SPEECH_MILLIS)
        }

        override fun onBufferReceived(buffer: ByteArray?) = Unit
        override fun onEvent(eventType: Int, params: Bundle?) = Unit

        private fun log(what: String) =
            context.logEvent(TAG, "$what at_ms=${SystemClock.elapsedRealtime() - startedAt}")
    }

    companion object {
        private const val TAG = "loopd.voice"
        private const val REQUEST_CODE = 4427

        private const val GOOGLE_SPEECH = "com.google.android.tts"

        /** The speech app says speech ended about 0.8 s after the last word: with this, about a second. */
        private const val AFTER_SPEECH_MILLIS = 300L

        /** No new words for this long is the end, also when noise goes on. */
        private const val QUIET_MILLIS = 3_000L
        private const val FIRST_WORDS_MILLIS = 7_000L
        private const val LAST_WORDS_MILLIS = 1_500L
        private const val BUSY_MILLIS = 150L

        /** More than any entry needs; it stops a speech app that fails at once each time. */
        private const val MAX_STARTS = 20

        /** How many ways one part may be heard, such as 5,000 and 52. */
        private const val READINGS = 4

        @Volatile private var instance: VoiceApiImpl? = null

        fun shared(context: Context): VoiceApiImpl = instance ?: synchronized(this) {
            instance ?: VoiceApiImpl(context.applicationContext).also { instance = it }
        }
    }
}

/**
 * The microphone, open from [open] to [close]. Its sound goes into the pipe of
 * the last [speakInto]; what is said while there is none waits for the next.
 */
private class Ear {
    private val pipes = ConcurrentLinkedQueue<ParcelFileDescriptor>()

    @Volatile private var closed = false

    fun speakInto(pipe: ParcelFileDescriptor) {
        pipes += pipe
    }

    fun close() {
        closed = true
    }

    /** False when the microphone can't be opened. The permission is checked before. */
    @SuppressLint("MissingPermission")
    fun open(): Boolean {
        val record = AudioRecord(
            MediaRecorder.AudioSource.VOICE_RECOGNITION, RATE, AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT, SECOND * 2,
        )
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            return false
        }
        thread(name = "loopd-ear") { listen(record) }
        return true
    }

    private fun listen(record: AudioRecord) {
        val waiting = ArrayDeque<ByteArray>()
        var out: OutputStream? = null
        try {
            record.startRecording()
            val chunk = ByteArray(SECOND / 20)
            while (!closed) {
                val read = record.read(chunk, 0, chunk.size)
                if (read <= 0) break
                waiting += chunk.copyOf(read)
                while (true) {
                    val next = pipes.poll() ?: break
                    out?.close()
                    out = ParcelFileDescriptor.AutoCloseOutputStream(next)
                }
                try {
                    while (out != null && waiting.isNotEmpty()) {
                        out.write(waiting.first())
                        waiting.removeFirst()
                    }
                } catch (_: IOException) {
                    // The speech app let go; the sound waits for its next start.
                    out?.close()
                    out = null
                }
            }
        } catch (_: IllegalStateException) {
            // The microphone was taken away: the words so far stay.
        } finally {
            record.release()
            out?.close()
            pipes.forEach { it.close() }
        }
    }

    companion object {
        const val RATE = 16_000

        /** The bytes of a second: two for each sample. */
        private const val SECOND = RATE * 2
    }
}

/** The words of one time of listening, said with pauses between them. */
internal class JoinedSpeech {
    /** Each part over so far, with the ways it may have been said, the best first. */
    private val parts = mutableListOf<List<String>>()
    private var now = ""

    val text: String get() = line(parts.map { it.first() })

    /** The line, then the same line with one part read another way. */
    val readings: List<String>
        get() {
            val best = parts.map { it.first() }
            val others = parts.flatMapIndexed { at, ways ->
                ways.drop(1).map { way -> line(best.toMutableList().also { it[at] = way }) }
            }
            return (listOf(line(best)) + others).filter { it.isNotBlank() }.distinct()
        }

    private fun line(said: List<String>) = (said + now).filter { it.isNotBlank() }.joinToString(" ")

    /** The words of this part so far. False when nothing is new. */
    fun partial(words: String): Boolean {
        if (words.isBlank() || words.trim() == now) return false
        now = words.trim()
        return true
    }

    /** This part is over. Without [ways], what was heard of it stays. False when nothing is new. */
    fun settle(ways: List<String>): Boolean {
        val said = ways.map { it.trim() }.filter { it.isNotEmpty() }.ifEmpty { listOfNotNull(now.ifEmpty { null }) }
        val fresh = said.isNotEmpty() && said.first() != now
        if (said.isNotEmpty()) parts += said
        now = ""
        return fresh
    }
}
