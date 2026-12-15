package com.mobiarmour.mobiarmour_feature_demo

import android.app.Activity

/**
 * Implements the Pigeon-generated [WifiHostApi] (WifiApi.g.kt).
 * Compared with WifiChannelHandler there are no string method names or
 * error codes: the compiler checks the contract.
 */
class WifiHostApiImpl(private val activity: Activity) : WifiHostApi {

    override fun getWifiInfo(): WifiInfo = when (val reading = WifiReader.read(activity)) {
        is WifiReading.Connected -> WifiInfo(status = WifiStatus.CONNECTED, ssid = reading.ssid)
        WifiReading.Disconnected ->
            WifiInfo(status = WifiStatus.DISCONNECTED, detail = "Not connected to Wi-Fi")
        WifiReading.PermissionDenied -> {
            requestLocationPermission(activity)
            WifiInfo(status = WifiStatus.DENIED, detail = "Location permission is required")
        }
        is WifiReading.Unavailable ->
            WifiInfo(status = WifiStatus.UNAVAILABLE, detail = reading.reason)
    }
}
