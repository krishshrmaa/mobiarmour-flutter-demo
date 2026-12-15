import 'package:flutter_test/flutter_test.dart';
import 'package:mobiarmour_feature_demo/models/push_event.dart';
import 'package:mobiarmour_feature_demo/services/push_log.dart';

PushEvent event(String id, [PushOrigin origin = PushOrigin.foreground]) =>
    PushEvent(
      id: id,
      title: 'Title $id',
      body: '',
      origin: origin,
      receivedAt: DateTime(2026, 12, 15),
    );

void main() {
  group('PushLog', () {
    test('keeps newest first', () {
      final log = PushLog()
        ..add(event('a'))
        ..add(event('b'));

      expect(log.events.map((e) => e.id), ['b', 'a']);
    });

    test('ignores a duplicate message id from the same origin', () {
      final log = PushLog();

      expect(log.add(event('a', PushOrigin.terminated)), isTrue);
      expect(log.add(event('a', PushOrigin.terminated)), isFalse);
      expect(log.events, hasLength(1));
    });

    test('keeps the same message once per origin', () {
      // Shown in the foreground, then tapped from background: two events.
      final log = PushLog()
        ..add(event('a', PushOrigin.foreground))
        ..add(event('a', PushOrigin.background));

      expect(log.events, hasLength(2));
    });

    test('abuse case: never grows beyond capacity', () {
      final log = PushLog(capacity: 3);
      for (var i = 0; i < 1000; i++) {
        log.add(event('$i'));
      }

      expect(log.events, hasLength(3));
      expect(log.events.first.id, '999');
    });

    test('an evicted id can be recorded again', () {
      final log = PushLog(capacity: 1)
        ..add(event('a'))
        ..add(event('b'));

      expect(log.add(event('a')), isTrue);
    });

    test('notifies listeners only for new events', () {
      final log = PushLog();
      var calls = 0;
      log.addListener(() => calls++);

      log
        ..add(event('a'))
        ..add(event('a'));

      expect(calls, 1);
    });

    test('events list cannot be modified from outside', () {
      final log = PushLog()..add(event('a'));

      expect(() => log.events.clear(), throwsUnsupportedError);
    });
  });
}
