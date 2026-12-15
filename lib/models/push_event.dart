import 'package:firebase_messaging/firebase_messaging.dart';

import '../core/channels.dart';

/// The app state a push was received or opened in.
enum PushOrigin {
  foreground('Foreground'),
  background('Opened from background'),
  terminated('Opened from terminated');

  const PushOrigin(this.label);
  final String label;
}

/// A validated, immutable view of an FCM message.
///
/// FCM payloads are external input: fields may be missing or oversized, so
/// they are checked and trimmed here, at the boundary, and nowhere else.
final class PushEvent {
  const PushEvent({
    required this.id,
    required this.title,
    required this.body,
    required this.origin,
    required this.receivedAt,
  });

  factory PushEvent.fromRemote(
    RemoteMessage message,
    PushOrigin origin, {
    DateTime? now,
  }) {
    final receivedAt = now ?? DateTime.now();
    return PushEvent(
      // Data-only or test messages may lack an id; fall back to a stable one.
      id: message.messageId ?? 'local-${receivedAt.microsecondsSinceEpoch}',
      title: _clean(message.notification?.title ?? _dataString(message, 'title'),
          fallback: '(no title)'),
      body: _clean(message.notification?.body ?? _dataString(message, 'body'),
          fallback: ''),
      origin: origin,
      receivedAt: receivedAt,
    );
  }

  final String id;
  final String title;
  final String body;
  final PushOrigin origin;
  final DateTime receivedAt;

  static String? _dataString(RemoteMessage message, String key) {
    final value = message.data[key];
    return value is String ? value : null;
  }

  static String _clean(String? raw, {required String fallback}) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return fallback;
    return text.length <= Limits.maxFieldLength
        ? text
        : '${text.substring(0, Limits.maxFieldLength)}…';
  }
}
