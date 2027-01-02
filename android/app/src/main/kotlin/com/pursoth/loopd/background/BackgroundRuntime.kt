package com.pursoth.loopd.background

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.util.Log
import java.io.File
import java.util.Date

/** The process-wide pieces of background execution (ADR 0013). */
class BackgroundRuntime private constructor(context: Context) {
    val gate = WriterGate()
    /** Where `LogStore` in Dart writes too: Flutter's application support directory. */
    val log = BackgroundRunLog(File(context.filesDir, "logs"))
    val headless = HeadlessEngineHost(context, gate, log)

    init {
        // Its place until 30 Dec 2026.
        File(context.noBackupFilesDir, "background/runs.log").delete()
        logCrashes()
        logExits(context)
    }

    /** A crash leaves its type and place in the log, never its message. Android handles it as before. */
    private fun logCrashes() {
        val android = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            val at = (error.stackTrace.firstOrNull { "loopd" in it.className } ?: error.stackTrace.firstOrNull())
                ?.let { "${it.className.substringAfterLast('.')}.${it.methodName}:${it.lineNumber}" }
            log.add("crashed type=${error.javaClass.simpleName} at=$at")
            android?.uncaughtException(thread, error)
        }
    }

    /**
     * How Loopd ended before, as Android tells it: a freeze, a crash in native
     * code or the phone closing it leaves no other line (each once).
     */
    private fun logExits(context: Context) {
        try {
            val notes = context.getSharedPreferences("log", Context.MODE_PRIVATE)
            val seen = notes.getLong("last_exit", 0)
            val exits = context.getSystemService(ActivityManager::class.java)
                .getHistoricalProcessExitReasons(null, 0, 20).filter { it.timestamp > seen }
                // HiOS keeps one ending twice.
                .distinctBy { it.pid to it.reason }
            for (exit in exits) {
                log.add("ended reason=${reasonOf(exit)} status=${exit.status} importance=${exit.importance}", at = Date(exit.timestamp))
            }
            exits.maxOfOrNull { it.timestamp }?.let { notes.edit().putLong("last_exit", it).apply() }
        } catch (e: RuntimeException) {
            log.add("exits_failed type=${e.javaClass.simpleName}")
        }
    }

    private fun reasonOf(exit: ApplicationExitInfo): String = when (exit.reason) {
        ApplicationExitInfo.REASON_EXIT_SELF -> "self"
        ApplicationExitInfo.REASON_SIGNALED -> "signaled"
        ApplicationExitInfo.REASON_LOW_MEMORY -> "low_memory"
        ApplicationExitInfo.REASON_CRASH -> "crash"
        ApplicationExitInfo.REASON_CRASH_NATIVE -> "crash_native"
        ApplicationExitInfo.REASON_ANR -> "froze"
        ApplicationExitInfo.REASON_INITIALIZATION_FAILURE -> "start_failed"
        ApplicationExitInfo.REASON_PERMISSION_CHANGE -> "permission_change"
        ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE -> "resource_use"
        ApplicationExitInfo.REASON_USER_REQUESTED -> "user"
        ApplicationExitInfo.REASON_PACKAGE_UPDATED -> "updated"
        else -> "other_${exit.reason}"
    }

    companion object {
        @Volatile private var instance: BackgroundRuntime? = null

        fun get(context: Context): BackgroundRuntime =
            instance ?: synchronized(this) {
                instance ?: BackgroundRuntime(context.applicationContext).also { instance = it }
            }
    }
}

/** Something to know in both logs: the phone's own (adb) and the one the owner can share. */
fun Context.logEvent(tag: String, event: String, part: String = BackgroundRunLog.APP) {
    Log.i(tag, event)
    BackgroundRuntime.get(this).log.add(event, part)
}

/** A reminder came up with its sound: only which kind, never what it says. */
fun Context.logPosted(kind: String) = BackgroundRuntime.get(this).log.add("posted kind=$kind", BackgroundRunLog.REMIND)
