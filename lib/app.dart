import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'bridge/wifi_bridge.dart';
import 'features/lottie/lottie_card.dart';
import 'features/push/push_card.dart';
import 'features/wifi/wifi_card.dart';
import 'models/push_event.dart';
import 'services/push_service.dart';

class FeatureDemoApp extends StatefulWidget {
  const FeatureDemoApp({
    super.key,
    required this.pushService,
    required this.wifiBridge,
  });

  final PushService pushService;
  final WifiBridge wifiBridge;

  @override
  State<FeatureDemoApp> createState() => _FeatureDemoAppState();
}

class _FeatureDemoAppState extends State<FeatureDemoApp> {
  final GlobalKey<ScaffoldMessengerState> _messenger =
      GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<PushEvent>? _foregroundSub;

  @override
  void initState() {
    super.initState();
    _foregroundSub =
        widget.pushService.foregroundEvents.listen(_showForegroundPush);
    unawaited(widget.pushService.start());
  }

  // Android does not show a system notification while the app is open, so
  // foreground pushes are surfaced in-app instead.
  void _showForegroundPush(PushEvent event) {
    _messenger.currentState?.showSnackBar(
      SnackBar(content: Text('${event.title}\n${event.body}')),
    );
  }

  @override
  void dispose() {
    unawaited(_foregroundSub?.cancel());
    unawaited(widget.pushService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Feature Demo',
      scaffoldMessengerKey: _messenger,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('Flutter Feature Demo')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const LottieCard(),
            const SizedBox(height: 16),
            WifiCard(bridge: widget.wifiBridge),
            const SizedBox(height: 16),
            PushCard(service: widget.pushService),
          ],
        ),
      ),
    );
  }
}
