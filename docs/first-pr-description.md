**Title:** Feature demo: FCM in 3 app states, Lottie, MethodChannel vs Pigeon
**Issue Link:** n/a
**Code Design Doc:** docs/DESIGN.md

## 1. Invariants (MUST)
- Push payloads are validated once, in `PushEvent.fromRemote` (fallbacks, 200-char cap, non-string data ignored).
- Push log holds at most 20 events; one entry per message id per origin.
- An SSID result is "found" only with a non-empty name (`sealed class SsidResult`).
- Native calls never throw into the UI; every failure is an explicit result case.
- FCM token is never logged in release and is masked on screen.

## 2. Execution Flow (SHOULD)
Input → FCM `RemoteMessage` / button tap
Validation → `PushEvent.fromRemote` / native permission + connection checks in `WifiReader`
Computation → map to `PushEvent` / `SsidResult`
Side Effects → `PushLog.add` (notifies UI), SnackBar; permission dialog on Android
Response → card re-renders from `PushLog` / status text

## 3. Determinism
- Only loop is bounded by the 20-event cap.
- Mutable state: `PushLog` (owned by `PushService`), token `ValueNotifier`, widget-local state. Table in DESIGN.md §4.
- Async: FCM streams; `start()` is idempotent; Wi-Fi card allows one call at a time.

## 4. Logic Simplicity
- One native reader shared by both bridges; one validation path for all three FCM states.

## 5. Performance / Footprint
- One pass per message; O(1) duplicate check; ≤ 20 small objects in memory. No optimizations needed.

## 6. Expressiveness & Safety
- Enums for push origin and Wi-Fi status, sealed classes for results, channel names and error codes as constants. Pigeon replaces strings with generated types.

## 7. System & Security Considerations
- Load: notification flood bounded by capacity + de-duplication.
- Dependency failure: no network / Play services → token unavailable, app keeps working; missing native handler → explicit "unavailable".
- Abuse: oversized/malformed payloads truncated; payload never executed or opened as a URL.
- Secrets: Firebase config files git-ignored.
- Logging: `[FCM]` and `[Wi-Fi]` debug logs.

## 8. Tests Included
- [x] Unit tests (PushEvent, PushLog, WifiBridge)
- [x] Edge-case tests (empty/whitespace fields, empty SSID, missing handler)
- [x] Abuse-case tests (10,000-char payload, 1,000 events, wrong data types)
- [ ] Concurrency tests: n/a (single isolate state; UI serializes Wi-Fi calls)
