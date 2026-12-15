import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'bridge/wifi_bridge.dart';
import 'firebase_options.dart';
import 'services/push_log.dart';
import 'services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Must be registered before runApp so pushes that arrive while the app is
  // in the background or killed are delivered to the background isolate.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final log = PushLog();
  runApp(FeatureDemoApp(
    pushService: PushService(log: log),
    wifiBridge: WifiBridge(),
  ));
}
