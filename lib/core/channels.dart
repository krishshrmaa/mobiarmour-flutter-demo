/// Names shared by Dart and native code. Defined once here so a typo can't
/// split the two sides; the Kotlin and Swift copies live in
/// WifiChannelHandler.kt and AppDelegate.swift and must match exactly.
abstract final class WifiChannelContract {
  static const String channel = 'com.mobiarmour.demo/wifi';
  static const String getSsid = 'getSsid';

  // Error codes the native side may return.
  static const String permissionDenied = 'PERMISSION_DENIED';
  static const String notConnected = 'NOT_CONNECTED';
  static const String unavailable = 'UNAVAILABLE';
}

/// App-wide limits. Bounded so memory use can't grow with push volume.
abstract final class Limits {
  static const int maxPushEvents = 20;
  static const int maxFieldLength = 200;
}
