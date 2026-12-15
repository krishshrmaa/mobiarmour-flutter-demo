import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobiarmour_feature_demo/core/channels.dart';
import 'package:mobiarmour_feature_demo/models/push_event.dart';

void main() {
  final now = DateTime(2026, 12, 15, 18);

  group('PushEvent.fromRemote', () {
    test('uses the notification title and body', () {
      final message = RemoteMessage(
        messageId: 'm1',
        notification: RemoteNotification(title: 'Hello', body: 'Test Notification'),
      );
      final event = PushEvent.fromRemote(message, PushOrigin.foreground, now: now);

      expect(event.id, 'm1');
      expect(event.title, 'Hello');
      expect(event.body, 'Test Notification');
      expect(event.origin, PushOrigin.foreground);
    });

    test('falls back to data fields for data-only messages', () {
      final message = RemoteMessage(
        messageId: 'm2',
        data: {'title': 'From data', 'body': 'payload'},
      );
      final event = PushEvent.fromRemote(message, PushOrigin.background, now: now);

      expect(event.title, 'From data');
      expect(event.body, 'payload');
    });

    test('edge case: empty message still produces a valid event', () {
      final message = RemoteMessage();
      final event = PushEvent.fromRemote(message, PushOrigin.terminated, now: now);

      expect(event.id, startsWith('local-'));
      expect(event.title, '(no title)');
      expect(event.body, isEmpty);
    });

    test('edge case: whitespace-only title is treated as missing', () {
      final message = RemoteMessage(
        notification: RemoteNotification(title: '   ', body: '  hi  '),
      );
      final event = PushEvent.fromRemote(message, PushOrigin.foreground, now: now);

      expect(event.title, '(no title)');
      expect(event.body, 'hi');
    });

    test('abuse case: oversized fields are truncated', () {
      final huge = 'x' * 10000;
      final message = RemoteMessage(
        notification: RemoteNotification(title: huge, body: huge),
      );
      final event = PushEvent.fromRemote(message, PushOrigin.foreground, now: now);

      expect(event.title.length, Limits.maxFieldLength + 1); // + ellipsis
      expect(event.body.length, Limits.maxFieldLength + 1);
    });

    test('abuse case: non-string data values are ignored', () {
      final message = RemoteMessage(data: {'title': 42});
      final event = PushEvent.fromRemote(message, PushOrigin.foreground, now: now);

      expect(event.title, '(no title)');
    });
  });
}
