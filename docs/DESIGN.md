# Code Design Doc: Flutter Feature Demo

| | |
|---|---|
| **Title** | FCM notifications, Lottie and Flutter-native bridges |
| **Authors** | Krish Sharma |
| **Date** | 15 Dec 2026 |
| **Reviewers** | _(engineering lead)_ |
| **Status** | In Review |

## 1. Problem Statement

Demonstrate, in one small app, three capabilities the MobiArmour app relies on:

1. **Push notifications (FCM)** received and opened correctly in all three app
   states: foreground, background and terminated.
2. **Lottie animations** with app-owned playback control.
3. **Flutter ↔ native communication**, compared two ways: a hand-written
   `MethodChannel` and a generated, type-safe **Pigeon** bridge. The native
   feature used is reading the connected Wi-Fi name (SSID), which needs a
   runtime permission and so exercises the error paths too.

User impact: a security alert that is not delivered, or delivered but lost when
the app was closed, is a failure of the product's core promise. The demo proves
each delivery path explicitly.

## 2. Invariants (Non-Negotiable Truths)

- **I1** Every push payload is validated at one boundary (`PushEvent.fromRemote`):
  missing fields get fallbacks, fields are capped at 200 characters, and
  non-string data values are ignored.
- **I2** The in-memory push log never holds more than 20 events.
- **I3** A message id is recorded at most once per origin (prevents duplicates
  when `getInitialMessage()` is re-delivered after a hot restart).
- **I4** A Wi-Fi result is "found" only with a non-empty SSID. "Connected but no
  name" cannot be represented in Dart and is reported as an error if native
  ever sends it.
- **I5** Native calls never throw into the UI: every failure maps to an
  explicit result case.
- **I6** The FCM token is never printed in release builds and is masked on screen.
- **I7** The background handler is a top-level `@pragma('vm:entry-point')`
  function, so release builds cannot tree-shake it away.

How they are enforced:

| Invariant | Mechanism |
|---|---|
| I1 | Factory constructor; fields are `final` |
| I2, I3 | `PushLog.add` with capacity check and `Set` of seen keys; list exposed as `UnmodifiableListView` |
| I4 | `sealed class SsidResult`; `SsidFound` asserts non-empty; Pigeon mapping checks `ssid` |
| I5 | `WifiBridge` catches `PlatformException` / `MissingPluginException` and returns a case |
| I6 | `kDebugMode` guard; `PushCard.mask` |
| I7 | Annotation + registration before `runApp` |

## 3. Flow Diagrams

### FCM: three app states

```mermaid
flowchart TD
    FCM[FCM server] --> D{App state?}
    D -->|Foreground| A[onMessage] --> V1[PushEvent.fromRemote: validate] --> L1[PushLog.add] --> S[SnackBar]
    D -->|Background| B[System tray notification] --> BG[Background isolate handler: log only]
    B -->|User taps| O[onMessageOpenedApp] --> V2[validate] --> L2[PushLog.add: background]
    D -->|Terminated| T[System tray notification]
    T -->|User taps, app cold-starts| I[getInitialMessage] --> V3[validate] --> L3[PushLog.add: terminated]
    L1 & L2 & L3 --> X{Duplicate id+origin?}
    X -->|Yes| Drop[Ignore]
    X -->|No| Cap{More than 20?} -->|Yes| Evict[Drop oldest]
```

Failure paths: permission denied → no notifications shown, app still works;
`getToken()` fails (no network / Play services) → token card says "not available",
logged with error code.

### Wi-Fi SSID: two bridges, one native reader

```mermaid
sequenceDiagram
    participant UI as WifiCard
    participant B as WifiBridge (Dart)
    participant MC as WifiChannelHandler.kt
    participant PG as WifiHostApiImpl.kt (Pigeon)
    participant R as WifiReader.kt
    UI->>B: viaMethodChannel()
    B->>MC: invokeMethod("getSsid")
    MC->>R: read()
    R-->>MC: WifiReading
    MC-->>B: String or error code
    B-->>UI: SsidResult
    UI->>B: viaPigeon()
    B->>PG: getWifiInfo()
    PG->>R: read()
    R-->>PG: WifiReading
    PG-->>B: WifiInfo(status, ssid, detail)
    B-->>UI: SsidResult
```

Permission denied → native asks for permission and returns `denied`; the user
taps again after granting. Location off or not on Wi-Fi → `disconnected`.
iOS → `unavailable` (see §10).

## 4. Determinism & State Management

| State | Owner | Mutated by |
|---|---|---|
| Push events | `PushLog` | `PushService` only, via `add` |
| FCM token | `PushService.token` (`ValueNotifier`) | `getToken`, `onTokenRefresh` |
| Animation playback | `_LottieCardState` (`AnimationController`) | Play/Pause button |
| Wi-Fi status text | `_WifiCardState` | its own `_read` |

- `PushService.start()` is idempotent; a second call does not add listeners.
- `WifiCard` allows one native call at a time (`_busy`), so results can't arrive
  out of order.
- All Dart state lives on the UI isolate. The background isolate only logs and
  shares no state.
- The only loops are bounded by the 20-event list.

## 5. Logic Simplification Strategy

- One native reader (`WifiReader`) serves both bridges, so their behaviour cannot drift.
- Both bridges return the same `SsidResult`; the UI has one `switch` for messages.
- All three FCM entry points share one validation path (`PushEvent.fromRemote`)
  and one store (`PushLog`).

## 6. Performance Model

- Data sizes: at most 20 events × 2 fields × 200 chars.
- `PushLog.add` is O(1) for the duplicate check (hash set) plus O(n) insert at
  the front with n ≤ 20.
- Lottie composition (2 KB JSON) is parsed once and cached by the `lottie` package.
- No work on the hot path beyond these.

## 7. API / Data Structures

```dart
enum PushOrigin { foreground, background, terminated }

final class PushEvent { id, title, body, origin, receivedAt }   // all final

sealed class SsidResult { Bridge via; }
  SsidFound(String ssid) | SsidNotConnected | SsidPermissionDenied | SsidUnavailable(String reason)
```

Pigeon contract (`pigeons/wifi_api.dart`):

```dart
enum WifiStatus { connected, disconnected, denied, unavailable }
class WifiInfo { WifiStatus status; String? ssid; String? detail; }
@HostApi() abstract class WifiHostApi { WifiInfo getWifiInfo(); }
```

MethodChannel contract (`lib/core/channels.dart`): channel
`com.mobiarmour.demo/wifi`, method `getSsid`, error codes `PERMISSION_DENIED`,
`NOT_CONNECTED`, `UNAVAILABLE`.

## 8. Security Model

- **Threat: malicious or malformed push payload.** Validated and length-capped at
  the boundary (I1); payload data is never executed, used as a URL or passed to native code.
- **Threat: notification flood.** Memory bounded (I2); duplicates ignored (I3).
- **Threat: token leakage.** Token masked on screen and not logged in release (I6).
  Copy is an explicit user action.
- **Threat: config leakage.** `google-services.json`, `GoogleService-Info.plist` and
  `firebase_options.dart` are git-ignored; each developer generates them with
  `flutterfire configure`.
- **Privacy.** The SSID can reveal location, so it is read only on a user tap,
  never stored, never sent anywhere. Location permission is requested only at
  that moment.

## 9. System & Operational Behavior

| Failure | Behaviour |
|---|---|
| Notification permission denied | App runs; no system notifications. Logged. |
| No network / Play services | Token "not available"; foreground pushes resume when FCM reconnects. |
| Native handler missing | `SsidUnavailable("native handler not registered")` |
| Pigeon not registered (iOS) | `SsidUnavailable("not supported on this platform")` |
| Lottie asset missing/corrupt | `errorBuilder` shows a text fallback |

Logging: `debugPrint` with `[FCM]` / `[Wi-Fi]` prefixes. Rollback: no
persistent data, so reverting the build is enough.

## 10. Alternatives Considered

- **`flutter_local_notifications` for foreground pushes:** gives a real system
  heads-up while the app is open. Rejected for the demo to keep dependencies
  minimal; a SnackBar shows the same event. Would be adopted in production.
- **MethodChannel only:** simplest, but contracts are strings, so a typo is a
  runtime error. Kept for comparison, Pigeon recommended.
- **EventChannel:** for continuous native → Dart streams (e.g. Wi-Fi changes).
  Not needed for a one-shot read.
- **iOS SSID via `NEHotspotNetwork`:** needs the Access Wi-Fi Information
  entitlement (paid developer account) plus location permission. Out of scope;
  iOS returns an explicit `UNAVAILABLE`.
- **`WifiManager.connectionInfo` vs `ConnectivityManager.NetworkCallback`:** the
  callback API is the non-deprecated route on Android 12+, but asynchronous.
  The synchronous call was kept for clarity; migrating is the first follow-up.

## 11. Final Recommendation

Use FCM's three entry points with a single validation boundary and a bounded,
de-duplicated store, and use **Pigeon** for new native bridges, because the
compiler enforces the contract that a MethodChannel leaves to convention.

## 12. Approval

- Engineering Lead:
- Security Lead:
- CTO:
