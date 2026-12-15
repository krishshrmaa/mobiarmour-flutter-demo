import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/channels.dart';
import '../models/ssid_result.dart';
import 'wifi_api.g.dart';

/// Reads the Wi-Fi name through two bridges so they can be compared:
///
/// 1. [viaMethodChannel]: hand-written. Method names, arguments and error
///    codes are strings both sides must agree on; mistakes appear at runtime.
/// 2. [viaPigeon]: generated from pigeons/wifi_api.dart. Types and method
///    names are checked by the Dart and Kotlin compilers.
///
/// Both return the same sealed [SsidResult] and never throw: every native
/// failure is mapped to an explicit case (guidelines §3: no silent catches).
class WifiBridge {
  WifiBridge({MethodChannel? channel, WifiHostApi? pigeonApi})
      : _channel = channel ?? const MethodChannel(WifiChannelContract.channel),
        _pigeon = pigeonApi ?? WifiHostApi();

  final MethodChannel _channel;
  final WifiHostApi _pigeon;

  Future<SsidResult> viaMethodChannel() async {
    const via = Bridge.methodChannel;
    try {
      final ssid =
          await _channel.invokeMethod<String>(WifiChannelContract.getSsid);
      return (ssid == null || ssid.isEmpty)
          ? const SsidNotConnected(via: via)
          : SsidFound(ssid, via: via);
    } on PlatformException catch (e) {
      debugPrint('[Wi-Fi] MethodChannel error ${e.code}: ${e.message}');
      return switch (e.code) {
        WifiChannelContract.permissionDenied =>
          const SsidPermissionDenied(via: via),
        WifiChannelContract.notConnected => const SsidNotConnected(via: via),
        _ => SsidUnavailable(e.message ?? e.code, via: via),
      };
    } on MissingPluginException {
      return const SsidUnavailable('native handler not registered', via: via);
    }
  }

  Future<SsidResult> viaPigeon() async {
    const via = Bridge.pigeon;
    try {
      final info = await _pigeon.getWifiInfo();
      return switch (info.status) {
        WifiStatus.connected => switch (info.ssid) {
            final String ssid when ssid.isNotEmpty => SsidFound(ssid, via: via),
            // Native broke the invariant (connected without a name).
            _ => const SsidUnavailable('connected but no SSID returned', via: via),
          },
        WifiStatus.disconnected => const SsidNotConnected(via: via),
        WifiStatus.denied => const SsidPermissionDenied(via: via),
        WifiStatus.unavailable =>
          SsidUnavailable(info.detail ?? 'not available', via: via),
      };
    } on PlatformException catch (e) {
      // Pigeon reports an unregistered host API (e.g. on iOS) as channel-error.
      debugPrint('[Wi-Fi] Pigeon error ${e.code}: ${e.message}');
      return SsidUnavailable(
        e.code == 'channel-error' ? 'not supported on this platform' : e.code,
        via: via,
      );
    }
  }
}
