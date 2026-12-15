import 'package:material_ui/material_ui.dart';

import '../../bridge/wifi_bridge.dart';
import '../../models/ssid_result.dart';

class WifiCard extends StatefulWidget {
  const WifiCard({super.key, required this.bridge});

  final WifiBridge bridge;

  @override
  State<WifiCard> createState() => _WifiCardState();
}

class _WifiCardState extends State<WifiCard> {
  String _status = 'Tap a button to read the Wi-Fi name';
  bool _busy = false;

  Future<void> _read(Future<SsidResult> Function() call) async {
    if (_busy) return; // one native call at a time
    setState(() => _busy = true);
    final result = await call();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Wi-Fi SSID (native code)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : () => _read(widget.bridge.viaMethodChannel),
              child: const Text('Get SSID via MethodChannel'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: _busy ? null : () => _read(widget.bridge.viaPigeon),
              child: const Text('Get SSID via Pigeon bridge'),
            ),
            const SizedBox(height: 12),
            Text(_status, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
