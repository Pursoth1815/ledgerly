package com.pursoth.loopd.bridge

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.location.LocationRequest
import android.net.Uri
import android.os.SystemClock
import android.provider.Settings
import com.pursoth.loopd.parking.BestFix
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

/**
 * Pigeon host implementation of [PlaceApi] (Phase 13, ADR 0025): Android's own
 * location, read once when the owner taps Parked here. No internet, no Play
 * services, no background location, and the place is never logged.
 */
class PlaceApiImpl private constructor(private val context: Context) : PlaceApi {
    private var activity: Activity? = null
    private var pending: (() -> Unit)? = null

    fun attach(activity: Activity?) {
        this.activity = activity
        if (activity == null) answered()
    }

    /** Called by [com.pursoth.loopd.LoopdActivity] with Android's answer. */
    fun onPermissionResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        answered()
        return true
    }

    override suspend fun find(): PlaceResult {
        if (!granted()) ask()
        if (!granted()) return nothing(PlaceStatus.DENIED)
        val locations = context.getSystemService(LocationManager::class.java)
        if (!locations.isLocationEnabled) return nothing(PlaceStatus.OFF)
        val fix = locate(locations) ?: return nothing(PlaceStatus.NOT_FOUND)
        return PlaceResult(PlaceStatus.FOUND, fix.latitude, fix.longitude, fix.accuracy.toDouble())
    }

    override fun openLocationSettings() {
        activity?.startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
    }

    override fun openInMaps(latitude: Double, longitude: Double): Boolean {
        val place = "$latitude,$longitude"
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse("geo:$place?q=$place(${Uri.encode("Parked here")})"))
        return try {
            (activity ?: return false).startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private suspend fun ask() {
        val host = activity ?: return
        suspendCancellableCoroutine { continuation ->
            answered()
            pending = { if (continuation.isActive) continuation.resume(Unit) }
            continuation.invokeOnCancellation { pending = null }
            host.requestPermissions(PERMISSIONS, REQUEST_CODE)
        }
    }

    private fun answered() {
        val waiting = pending
        pending = null
        waiting?.invoke()
    }

    /** The first good fix, or the best one once the time is up. */
    private suspend fun locate(locations: LocationManager): Location? {
        val provider = listOf(LocationManager.FUSED_PROVIDER, LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
            .firstOrNull { locations.hasProvider(it) && locations.isProviderEnabled(it) } ?: return null
        val fixes = BestFix<Location>()
        var listener: LocationListener? = null
        try {
            withTimeoutOrNull(FIND_MILLIS) {
                suspendCancellableCoroutine<Unit> { continuation ->
                    val onFix = LocationListener { fix ->
                        val age = (SystemClock.elapsedRealtimeNanos() - fix.elapsedRealtimeNanos) / 1_000_000
                        val metres = if (fix.hasAccuracy()) fix.accuracy else Float.MAX_VALUE
                        if (fixes.offer(fix, metres, age) && continuation.isActive) continuation.resume(Unit)
                    }
                    listener = onFix
                    locations.requestLocationUpdates(
                        provider,
                        LocationRequest.Builder(500).setQuality(LocationRequest.QUALITY_HIGH_ACCURACY).build(),
                        context.mainExecutor,
                        onFix,
                    )
                }
            }
        } catch (_: SecurityException) {
            // The permission was taken back meanwhile: no place.
            return null
        } finally {
            listener?.let(locations::removeUpdates)
        }
        return fixes.best
    }

    private fun nothing(status: PlaceStatus) = PlaceResult(status, 0.0, 0.0, 0.0)

    /** Only the precise location finds a vehicle; the rough one is off by kilometres. */
    private fun granted() =
        context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    companion object {
        private const val REQUEST_CODE = 4419
        private const val FIND_MILLIS = 15_000L

        /** Android ignores a request for the precise location on its own. */
        private val PERMISSIONS =
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)

        @Volatile private var instance: PlaceApiImpl? = null

        fun shared(context: Context): PlaceApiImpl = instance ?: synchronized(this) {
            instance ?: PlaceApiImpl(context.applicationContext).also { instance = it }
        }
    }
}
