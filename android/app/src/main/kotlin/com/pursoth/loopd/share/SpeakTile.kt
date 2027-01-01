package com.pursoth.loopd.share

import android.app.PendingIntent
import android.content.Intent
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * "Speak to Loopd" in the quick settings, from any app (canvas 42g; owner,
 * 1 Jan 2027). It has nothing to turn on, so it never looks on. On the lock
 * screen Android asks for the phone's unlock first, then App lock as usual.
 */
class SpeakTile : TileService() {
    override fun onStartListening() {
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            updateTile()
        }
    }

    override fun onClick() {
        if (isLocked) unlockAndRun(::speak) else speak()
    }

    private fun speak() =
        startActivityAndCollapse(
            PendingIntent.getActivity(
                this,
                0,
                Intent(this, SpeakActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_IMMUTABLE,
            ),
        )
}
