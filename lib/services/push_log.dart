import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../core/channels.dart';
import '../models/push_event.dart';

/// In-memory list of received pushes, newest first.
///
/// Invariants:
/// - never holds more than [capacity] events (oldest are dropped);
/// - the same message id is recorded at most once per origin, so a
///   re-delivered `getInitialMessage()` after hot restart is not duplicated.
class PushLog extends ChangeNotifier {
  PushLog({this.capacity = Limits.maxPushEvents})
      : assert(capacity > 0, 'capacity must be positive');

  final int capacity;
  final List<PushEvent> _events = [];
  final Set<String> _seen = {};

  UnmodifiableListView<PushEvent> get events => UnmodifiableListView(_events);

  /// Returns false when the event was a duplicate and was ignored.
  bool add(PushEvent event) {
    final key = '${event.origin.name}:${event.id}';
    if (!_seen.add(key)) return false;

    _events.insert(0, event);
    if (_events.length > capacity) {
      final dropped = _events.removeLast();
      _seen.remove('${dropped.origin.name}:${dropped.id}');
    }
    notifyListeners();
    return true;
  }
}
