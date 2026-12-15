# MobiArmour Flutter Feature Demo

A small Flutter app that demonstrates:

| Feature | What it shows |
|---|---|
| **Push notifications (FCM)** | Delivery and tap handling in **foreground, background and terminated** states |
| **Lottie animation** | A looping animation with app-controlled Play / Pause |
| **MethodChannel** | Hand-written Flutter → Kotlin call that reads the Wi-Fi name (SSID) |
| **Pigeon** | The same call through a generated, type-safe bridge, for comparison |

Design decisions, invariants and the security model are in
**[docs/DESIGN.md](docs/DESIGN.md)** (MobiArmour Code Design Doc template).

## Screenshots

| Home | Foreground push | Opened from terminated |
|---|---|---|
| ![](docs/screenshots/home.png) | ![](docs/screenshots/foreground.png) | ![](docs/screenshots/terminated.png) |

> FCM tokens and Wi-Fi names are blurred in screenshots.

## How each feature works

### FCM in three app states

| App state | What happens | Code |
|---|---|---|
| **Foreground** | Android shows no system notification while the app is open, so the app receives it in `FirebaseMessaging.onMessage` and shows a SnackBar plus a list entry. | `PushService._onForeground` |
| **Background** | The system tray shows the notification. A background isolate runs `firebaseMessagingBackgroundHandler`. Tapping it fires `onMessageOpenedApp`. | `push_service.dart` |
| **Terminated** | The system tray shows it; tapping cold-starts the app, and `getInitialMessage()` returns the message that opened it. | `PushService.start` |

Every message passes through one validation point (`PushEvent.fromRemote`) and
is stored in a bounded, de-duplicated `PushLog` (max 20).

The background handler must be a **top-level** function annotated
`@pragma('vm:entry-point')` and registered **before** `runApp`, because it runs
in a separate isolate with no access to app state.

### Lottie

`Lottie.asset` is driven by the widget's own `AnimationController`: the duration
is taken from the composition in `onLoaded`, then `repeat()` / `stop()` handle
Play / Pause. `errorBuilder` covers a missing or corrupt file.

### MethodChannel vs Pigeon

Both bridges call the same Kotlin `WifiReader`, so only the bridge differs.

| | MethodChannel | Pigeon |
|---|---|---|
| Contract | Strings (`"getSsid"`, `"PERMISSION_DENIED"`) both sides must match | `pigeons/wifi_api.dart`, code generated for Dart and Kotlin |
| Errors found | At runtime | At compile time |
| Return type | `String?` + error codes | `WifiInfo { WifiStatus status; String? ssid; }` |
| Files | `lib/bridge/wifi_bridge.dart`, `WifiChannelHandler.kt` | `pigeons/wifi_api.dart`, `WifiHostApiImpl.kt` |

On Android the SSID requires `ACCESS_FINE_LOCATION` and Location switched on.
On iOS it requires a paid entitlement, so iOS returns an explicit "unavailable".

## Project structure

```
lib/
├── main.dart                  # Firebase init, background handler registration
├── app.dart                   # MaterialApp, SnackBar for foreground pushes
├── core/channels.dart         # channel names, error codes, limits
├── models/                    # PushEvent, SsidResult (sealed)
├── services/                  # PushService (FCM), PushLog
├── bridge/                    # WifiBridge + generated wifi_api.g.dart
└── features/                  # lottie/, wifi/, push/ cards
pigeons/wifi_api.dart          # Pigeon contract
android/app/src/main/kotlin/…  # MainActivity, WifiReader, WifiChannelHandler, WifiHostApiImpl
docs/DESIGN.md                 # Code Design Doc
.github/pull_request_template.md
```

## Setup

Requirements: Flutter stable with Dart 3.14+, a Firebase project, an Android device.

```bash
flutter pub get

# 1. Firebase (creates lib/firebase_options.dart and google-services.json,
#    which are git-ignored on purpose)
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,ios

# 2. Regenerate the Pigeon bridge (only after editing pigeons/wifi_api.dart)
dart run pigeon --input pigeons/wifi_api.dart

# 3. Run
flutter run
```

## Testing

```bash
flutter analyze
flutter test
```

| File | Covers |
|---|---|
| `test/push_event_test.dart` | Payload validation: missing, whitespace, oversized and wrong-type fields |
| `test/push_log_test.dart` | Ordering, de-duplication, capacity bound (1,000 events → 20 max) |
| `test/wifi_bridge_test.dart` | Every MethodChannel and Pigeon outcome, including missing handlers |
| `test/widget_test.dart` | WifiCard end-to-end with fake bridges; token masking |

### Manual test: the three FCM states

1. Run the app, tap **Copy** next to the token.
2. Firebase Console → Messaging → **Send test message** → paste the token.
3. **Foreground:** keep the app open → SnackBar + "Foreground" entry.
4. **Background:** press Home, send → notification in tray → tap → "Opened from background".
5. **Terminated:** swipe the app away from Recents, send → tap → "Opened from terminated".

## Known limitations

- iOS: no SSID (entitlement), and APNs key must be uploaded to Firebase for pushes.
- `WifiManager.connectionInfo` is deprecated on Android 12+; see DESIGN.md §10.
- Push history is in memory only and clears when the app restarts.
