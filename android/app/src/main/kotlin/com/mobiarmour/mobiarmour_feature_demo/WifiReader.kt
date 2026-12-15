package com.mobiarmour.mobiarmour_feature_demo

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.wifi.WifiManager

/** Every outcome of reading the Wi-Fi name. Both bridges map from this one type. */
sealed class WifiReading {
    data class Connected(val ssid: String) : WifiReading()
    data object Disconnected : WifiReading()
    data object PermissionDenied : WifiReading()
    data class Unavailable(val reason: String) : WifiReading()
}

/**
 * Single source of truth for reading the SSID, shared by the MethodChannel
 * and the Pigeon bridge so both always behave identically.
 *
 * Android only returns the real SSID when ACCESS_FINE_LOCATION is granted
 * and Location is switched on; otherwise it returns "<unknown ssid>".
 */
object WifiReader {
    private const val UNKNOWN_SSID = "<unknown ssid>"

    fun read(context: Context): WifiReading {
        val granted = context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        if (!granted) return WifiReading.PermissionDenied

        val wifi = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            ?: return WifiReading.Unavailable("Wi-Fi service not available")

        // connectionInfo is deprecated from API 31 in favour of a
        // NetworkCallback; kept here because it is synchronous and still
        // returns the SSID for the foreground app.
        @Suppress("DEPRECATION")
        val info = wifi.connectionInfo ?: return WifiReading.Disconnected

        @Suppress("DEPRECATION")
        val raw = info.ssid
        if (raw.isNullOrBlank() || raw == UNKNOWN_SSID || info.networkId == -1) {
            return WifiReading.Disconnected
        }
        // Android wraps UTF-8 names in double quotes.
        return WifiReading.Connected(raw.removeSurrounding("\""))
    }
}
