package com.mobiarmour.mobiarmour_feature_demo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var wifiChannel: WifiChannelHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // 1) Hand-written MethodChannel
        wifiChannel = WifiChannelHandler(this).also { it.register(messenger) }

        // 2) Pigeon-generated, type-safe bridge (WifiApi.g.kt)
        WifiHostApi.setUp(messenger, WifiHostApiImpl(this))
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // Unregister both bridges so they don't hold on to this Activity.
        wifiChannel?.dispose()
        wifiChannel = null
        WifiHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, null)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
