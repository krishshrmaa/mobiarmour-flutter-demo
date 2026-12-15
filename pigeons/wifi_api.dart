// Pigeon schema: the single source of truth for the typed Wi-Fi bridge.
//
// Regenerate after any change:
//   dart run pigeon --input pigeons/wifi_api.dart
//
// No Swift output on purpose: reading the SSID on iOS needs the paid
// "Access Wi-Fi Information" entitlement, so iOS answers through the
// MethodChannel with an explicit UNAVAILABLE error instead (see README).
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/bridge/wifi_api.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/com/mobiarmour/mobiarmour_feature_demo/WifiApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.mobiarmour.mobiarmour_feature_demo'),
    dartPackageName: 'mobiarmour_feature_demo',
  ),
)
/// Every state the native side can report. Single words so the generated
/// Kotlin (CONNECTED…) and Dart (connected…) names stay predictable.
enum WifiStatus { connected, disconnected, denied, unavailable }

/// Invariant: [ssid] is non-null if and only if [status] is connected.
class WifiInfo {
  WifiInfo({required this.status, this.ssid, this.detail});

  WifiStatus status;
  String? ssid;

  /// Human-readable reason for the non-connected states.
  String? detail;
}

/// Implemented in Kotlin (WifiHostApiImpl.kt), called from Dart.
@HostApi()
abstract class WifiHostApi {
  WifiInfo getWifiInfo();
}
