package com.mobiarmour.mobiarmour_feature_demo

import android.Manifest
import android.app.Activity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Hand-written MethodChannel. Names must match lib/core/channels.dart.
 *
 * Dart -> Kotlin: getSsid() returns the SSID string, or an error with code
 * PERMISSION_DENIED / NOT_CONNECTED / UNAVAILABLE.
 */
class WifiChannelHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "com.mobiarmour.demo/wifi"
        const val GET_SSID = "getSsid"
        const val LOCATION_REQUEST_CODE = 4101
    }

    private var channel: MethodChannel? = null

    fun register(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    fun dispose() {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != GET_SSID) {
            result.notImplemented()
            return
        }
        when (val reading = WifiReader.read(activity)) {
            is WifiReading.Connected -> result.success(reading.ssid)
            WifiReading.Disconnected ->
                result.error("NOT_CONNECTED", "Not connected to Wi-Fi", null)
            WifiReading.PermissionDenied -> {
                requestLocationPermission(activity)
                result.error("PERMISSION_DENIED", "Location permission is required", null)
            }
            is WifiReading.Unavailable -> result.error("UNAVAILABLE", reading.reason, null)
        }
    }
}

/** Shows the system permission dialog; the user taps the button again afterwards. */
fun requestLocationPermission(activity: Activity) {
    activity.requestPermissions(
        arrayOf(Manifest.permission.ACCESS_FINE_LOCATION),
        WifiChannelHandler.LOCATION_REQUEST_CODE,
    )
}
