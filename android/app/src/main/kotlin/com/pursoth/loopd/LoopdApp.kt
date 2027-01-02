package com.pursoth.loopd

import android.app.Application
import com.pursoth.loopd.background.BackgroundRuntime

/**
 * Starts the log with every Loopd process, before anything else: one opened
 * only for an alarm or a button crashed without a line (2 Jan 2027).
 */
class LoopdApp : Application() {
    override fun onCreate() {
        super.onCreate()
        BackgroundRuntime.get(this)
    }
}
