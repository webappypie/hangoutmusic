package com.webappypie.hangoutmusic.location

import android.annotation.SuppressLint
import android.content.Context
import android.location.Address
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.CancellationSignal
import androidx.core.content.ContextCompat
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import java.util.Locale
import kotlin.coroutines.resume

/**
 * One-shot approximate area lookup.
 *
 * Privacy design: uses ACCESS_COARSE_LOCATION only, takes a single fix (no
 * updates, no background), reverse-geocodes on-device via the platform
 * Geocoder, and returns only country / admin area / locality. Coordinates are
 * never returned to Flutter, logged or stored.
 */
object CoarseAreaResolver {

    sealed class Result {
        data class Area(val countryCode: String, val countryName: String, val adminArea: String, val locality: String) : Result()
        data class Unavailable(val reason: String) : Result()
    }

    @SuppressLint("MissingPermission") // Caller checks ACCESS_COARSE_LOCATION.
    suspend fun resolve(context: Context): Result {
        val lm = ContextCompat.getSystemService(context, LocationManager::class.java)
            ?: return Result.Unavailable("Location service unavailable")
        val enabled = runCatching {
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
        }.getOrDefault(false)
        if (!enabled) return Result.Unavailable("Location is turned off on this phone")
        if (!Geocoder.isPresent()) return Result.Unavailable("This phone can't look up places")

        val location = currentFix(context, lm) ?: lastKnown(lm)
            ?: return Result.Unavailable("No location fix available")

        val address = reverseGeocode(context, location.latitude, location.longitude)
            ?: return Result.Unavailable("Area lookup failed")
        val code = address.countryCode?.uppercase(Locale.ROOT).orEmpty()
        if (code.length != 2) return Result.Unavailable("Country unknown")
        return Result.Area(
            countryCode = code,
            countryName = address.countryName.orEmpty(),
            adminArea = address.adminArea.orEmpty(),
            locality = address.locality.orEmpty(),
        )
    }

    @SuppressLint("MissingPermission")
    private suspend fun currentFix(context: Context, lm: LocationManager): Location? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val provider = when {
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            else -> LocationManager.GPS_PROVIDER
        }
        return withTimeoutOrNull(12_000) {
            suspendCancellableCoroutine { cont ->
                val signal = CancellationSignal()
                cont.invokeOnCancellation { signal.cancel() }
                lm.getCurrentLocation(provider, signal, ContextCompat.getMainExecutor(context)) { loc ->
                    if (cont.isActive) cont.resume(loc)
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun lastKnown(lm: LocationManager): Location? {
        val maxAgeMs = 6 * 60 * 60 * 1000L
        return listOf(LocationManager.NETWORK_PROVIDER, LocationManager.PASSIVE_PROVIDER, LocationManager.GPS_PROVIDER)
            .mapNotNull { p -> runCatching { lm.getLastKnownLocation(p) }.getOrNull() }
            .filter { System.currentTimeMillis() - it.time < maxAgeMs }
            .maxByOrNull { it.time }
    }

    private suspend fun reverseGeocode(context: Context, lat: Double, lon: Double): Address? {
        val geocoder = Geocoder(context, Locale.getDefault())
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            withTimeoutOrNull(10_000) {
                suspendCancellableCoroutine { cont ->
                    geocoder.getFromLocation(lat, lon, 1, object : Geocoder.GeocodeListener {
                        override fun onGeocode(addresses: MutableList<Address>) {
                            if (cont.isActive) cont.resume(addresses.firstOrNull())
                        }

                        override fun onError(errorMessage: String?) {
                            if (cont.isActive) cont.resume(null)
                        }
                    })
                }
            }
        } else {
            withContext(Dispatchers.IO) {
                @Suppress("DEPRECATION")
                runCatching { geocoder.getFromLocation(lat, lon, 1)?.firstOrNull() }.getOrNull()
            }
        }
    }

}
