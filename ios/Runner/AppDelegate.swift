import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var wifiChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WifiChannel") else {
      return
    }

    // Same channel name as lib/core/channels.dart. Reading the SSID on iOS
    // needs the "Access Wi-Fi Information" entitlement (paid Apple developer
    // account), so iOS answers with an explicit error instead of failing
    // silently. The Pigeon bridge is Android-only (see pigeons/wifi_api.dart).
    let channel = FlutterMethodChannel(
      name: "com.mobiarmour.demo/wifi",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "getSsid" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(FlutterError(
        code: "UNAVAILABLE",
        message: "Wi-Fi name on iOS needs the Access Wi-Fi Information entitlement",
        details: nil
      ))
    }
    wifiChannel = channel
  }
}
