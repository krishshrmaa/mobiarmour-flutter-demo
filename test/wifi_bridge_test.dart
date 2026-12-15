import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobiarmour_feature_demo/bridge/wifi_api.g.dart';
import 'package:mobiarmour_feature_demo/bridge/wifi_bridge.dart';
import 'package:mobiarmour_feature_demo/core/channels.dart';
import 'package:mobiarmour_feature_demo/models/ssid_result.dart';

/// Stands in for the Kotlin side of the Pigeon bridge.
class FakeWifiApi extends WifiHostApi {
  FakeWifiApi(this.answer);

  final Future<WifiInfo> Function() answer;

  @override
  Future<WifiInfo> getWifiInfo() => answer();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(WifiChannelContract.channel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  WifiBridge bridgeWithChannel(Future<Object?> Function(MethodCall) handler) {
    messenger.setMockMethodCallHandler(channel, handler);
    return WifiBridge(
      pigeonApi: FakeWifiApi(() async => WifiInfo(status: WifiStatus.unavailable)),
    );
  }

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('viaMethodChannel', () {
    test('returns the SSID', () async {
      final bridge = bridgeWithChannel((call) async {
        expect(call.method, WifiChannelContract.getSsid);
        return 'OfficeWiFi';
      });

      final result = await bridge.viaMethodChannel();
      expect(result, isA<SsidFound>().having((r) => r.ssid, 'ssid', 'OfficeWiFi'));
    });

    test('maps PERMISSION_DENIED', () async {
      final bridge = bridgeWithChannel((_) async =>
          throw PlatformException(code: WifiChannelContract.permissionDenied));

      expect(await bridge.viaMethodChannel(), isA<SsidPermissionDenied>());
    });

    test('maps NOT_CONNECTED', () async {
      final bridge = bridgeWithChannel((_) async =>
          throw PlatformException(code: WifiChannelContract.notConnected));

      expect(await bridge.viaMethodChannel(), isA<SsidNotConnected>());
    });

    test('edge case: empty string is treated as not connected', () async {
      final bridge = bridgeWithChannel((_) async => '');

      expect(await bridge.viaMethodChannel(), isA<SsidNotConnected>());
    });

    test('unknown error code becomes Unavailable with the message', () async {
      final bridge = bridgeWithChannel((_) async =>
          throw PlatformException(code: 'WEIRD', message: 'boom'));

      final result = await bridge.viaMethodChannel();
      expect(result, isA<SsidUnavailable>().having((r) => r.reason, 'reason', 'boom'));
    });

    test('missing native handler does not throw', () async {
      final bridge = WifiBridge(
        pigeonApi: FakeWifiApi(() async => WifiInfo(status: WifiStatus.unavailable)),
      );

      expect(await bridge.viaMethodChannel(), isA<SsidUnavailable>());
    });
  });

  group('viaPigeon', () {
    WifiBridge bridgeWithPigeon(Future<WifiInfo> Function() answer) =>
        WifiBridge(pigeonApi: FakeWifiApi(answer));

    test('returns the SSID', () async {
      final bridge = bridgeWithPigeon(
          () async => WifiInfo(status: WifiStatus.connected, ssid: 'OfficeWiFi'));

      final result = await bridge.viaPigeon();
      expect(result, isA<SsidFound>().having((r) => r.via, 'via', Bridge.pigeon));
    });

    test('maps denied and disconnected', () async {
      expect(
        await bridgeWithPigeon(() async => WifiInfo(status: WifiStatus.denied))
            .viaPigeon(),
        isA<SsidPermissionDenied>(),
      );
      expect(
        await bridgeWithPigeon(() async => WifiInfo(status: WifiStatus.disconnected))
            .viaPigeon(),
        isA<SsidNotConnected>(),
      );
    });

    test('invariant violation: connected without SSID is reported, not shown',
        () async {
      final bridge =
          bridgeWithPigeon(() async => WifiInfo(status: WifiStatus.connected));

      expect(await bridge.viaPigeon(), isA<SsidUnavailable>());
    });

    test('unregistered host API (iOS) becomes Unavailable', () async {
      final bridge = bridgeWithPigeon(
          () async => throw PlatformException(code: 'channel-error'));

      final result = await bridge.viaPigeon();
      expect(result,
          isA<SsidUnavailable>().having((r) => r.reason, 'reason', contains('not supported')));
    });
  });
}
