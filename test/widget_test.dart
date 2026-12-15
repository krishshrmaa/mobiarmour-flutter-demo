import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobiarmour_feature_demo/bridge/wifi_api.g.dart';
import 'package:mobiarmour_feature_demo/bridge/wifi_bridge.dart';
import 'package:mobiarmour_feature_demo/core/channels.dart';
import 'package:mobiarmour_feature_demo/features/push/push_card.dart';
import 'package:mobiarmour_feature_demo/features/wifi/wifi_card.dart';

class FakeWifiApi extends WifiHostApi {
  @override
  Future<WifiInfo> getWifiInfo() async =>
      WifiInfo(status: WifiStatus.connected, ssid: 'PigeonNet');
}

void main() {
  group('PushCard.mask', () {
    test('hides the middle of a long token', () {
      final masked = PushCard.mask('abcdefgh${'x' * 100}12345678');
      expect(masked, 'abcdefgh…12345678');
    });

    test('leaves a short value unchanged', () {
      expect(PushCard.mask('short'), 'short');
    });
  });

  testWidgets('WifiCard shows the result from each bridge', (tester) async {
    const channel = MethodChannel(WifiChannelContract.channel);
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (_) async => 'ChannelNet');
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: WifiCard(bridge: WifiBridge(pigeonApi: FakeWifiApi()))),
    ));
    expect(find.text('Tap a button to read the Wi-Fi name'), findsOneWidget);

    await tester.tap(find.text('Get SSID via MethodChannel'));
    await tester.pumpAndSettle();
    expect(find.text('MethodChannel: ChannelNet'), findsOneWidget);

    await tester.tap(find.text('Get SSID via Pigeon bridge'));
    await tester.pumpAndSettle();
    expect(find.text('Pigeon: PigeonNet'), findsOneWidget);
  });
}
