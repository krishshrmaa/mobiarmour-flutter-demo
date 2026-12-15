import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/push_event.dart';
import 'push_log.dart';

/// Runs in a separate background isolate when a push arrives while the app
/// is in the background or terminated. It has no access to the UI or to
/// [PushLog], so it only logs. The system tray shows notification messages
/// by itself; a tap is reported later through [PushService].
///
/// Must be a top-level function marked as an entry point, otherwise release
/// builds strip it and background delivery silently stops working.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] background message ${message.messageId}');
}

/// Connects Firebase Cloud Messaging to the app.
///
/// Execution flow (guidelines §2):
///   permission → token → listeners → initial message → events into [PushLog]
///
/// The three app states are handled by three distinct FCM entry points:
/// - foreground: [FirebaseMessaging.onMessage]
/// - background, user taps the notification: [FirebaseMessaging.onMessageOpenedApp]
/// - terminated, user taps the notification: [FirebaseMessaging.getInitialMessage]
class PushService {
  PushService({required this.log, FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final PushLog log;
  final FirebaseMessaging _messaging;

  /// Current FCM registration token; null until fetched or if fetching failed.
  final ValueNotifier<String?> token = ValueNotifier<String?>(null);

  /// Emits foreground pushes so the UI can show a SnackBar.
  final StreamController<PushEvent> _foreground =
      StreamController<PushEvent>.broadcast();
  Stream<PushEvent> get foregroundEvents => _foreground.stream;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _started = false;

  /// Idempotent: calling it twice does not register duplicate listeners.
  Future<void> start() async {
    if (_started) return;
    _started = true;

    final settings = await _messaging.requestPermission();
    debugPrint('[FCM] permission: ${settings.authorizationStatus.name}');

    // iOS: show notifications even while the app is open.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    await _loadToken();
    _subscriptions
      ..add(_messaging.onTokenRefresh.listen((t) => token.value = t))
      ..add(FirebaseMessaging.onMessage.listen(_onForeground))
      ..add(FirebaseMessaging.onMessageOpenedApp
          .listen((m) => log.add(PushEvent.fromRemote(m, PushOrigin.background))));

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      log.add(PushEvent.fromRemote(initial, PushOrigin.terminated));
    }
  }

  void _onForeground(RemoteMessage message) {
    final event = PushEvent.fromRemote(message, PushOrigin.foreground);
    if (log.add(event)) _foreground.add(event);
  }

  Future<void> _loadToken() async {
    try {
      token.value = await _messaging.getToken();
      // The token identifies this device: never print it in release builds.
      if (kDebugMode) debugPrint('[FCM] token: ${token.value}');
    } on FirebaseException catch (e) {
      // Typical cause: no network or Google Play services. The app keeps
      // working; the token card shows that it is unavailable.
      debugPrint('[FCM] getToken failed: ${e.code} ${e.message}');
    }
  }

  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
    await _foreground.close();
    token.dispose();
  }
}
