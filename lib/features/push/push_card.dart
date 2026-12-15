import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/push_event.dart';
import '../../services/push_service.dart';

class PushCard extends StatelessWidget {
  const PushCard({super.key, required this.service});

  final PushService service;

  /// The token identifies this device, so the screen shows only its ends.
  /// Copy still gives the full value for pasting into Firebase Console.
  static String mask(String token) => token.length <= 16
      ? token
      : '${token.substring(0, 8)}…${token.substring(token.length - 8)}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Push notifications (FCM)', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            ValueListenableBuilder<String?>(
              valueListenable: service.token,
              builder: (context, token, _) => token == null
                  ? const Text('Token not available yet')
                  : Row(
                      children: [
                        Expanded(
                          child: Text('Token: ${mask(token)}',
                              style: const TextStyle(fontFamily: 'monospace')),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Copy'),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: token));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Token copied')),
                            );
                          },
                        ),
                      ],
                    ),
            ),
            const Divider(height: 24),
            ListenableBuilder(
              listenable: service.log,
              builder: (context, _) {
                final events = service.log.events;
                if (events.isEmpty) {
                  return const Text(
                      'No pushes yet. Send one from Firebase Console.');
                }
                return Column(
                  children: [for (final e in events) _PushTile(event: e)],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PushTile extends StatelessWidget {
  const _PushTile({required this.event});

  final PushEvent event;

  IconData get _icon => switch (event.origin) {
        PushOrigin.foreground => Icons.notifications_active,
        PushOrigin.background => Icons.open_in_new,
        PushOrigin.terminated => Icons.power_settings_new,
      };

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(_icon),
      title: Text(event.title),
      subtitle: Text(
          [event.origin.label, if (event.body.isNotEmpty) event.body].join('\n')),
      isThreeLine: event.body.isNotEmpty,
    );
  }
}
