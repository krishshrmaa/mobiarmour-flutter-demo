/// Every outcome of "read the Wi-Fi name", whichever bridge produced it.
///
/// Sealed, so the UI must handle each case and an impossible state
/// (for example "connected but no name") cannot be represented.
sealed class SsidResult {
  const SsidResult({required this.via});

  /// Which bridge answered, shown in the UI for the comparison demo.
  final Bridge via;
}

enum Bridge {
  methodChannel('MethodChannel'),
  pigeon('Pigeon');

  const Bridge(this.label);
  final String label;
}

final class SsidFound extends SsidResult {
  const SsidFound(this.ssid, {required super.via})
      : assert(ssid != '', 'An empty SSID must be reported as SsidNotConnected');

  final String ssid;
}

final class SsidNotConnected extends SsidResult {
  const SsidNotConnected({required super.via});
}

final class SsidPermissionDenied extends SsidResult {
  const SsidPermissionDenied({required super.via});
}

final class SsidUnavailable extends SsidResult {
  const SsidUnavailable(this.reason, {required super.via});

  final String reason;
}

extension SsidResultText on SsidResult {
  String get message => switch (this) {
        SsidFound(:final ssid) => '${via.label}: $ssid',
        SsidNotConnected() =>
          '${via.label}: not connected to Wi-Fi (or Location is off)',
        SsidPermissionDenied() =>
          '${via.label}: allow location access, then tap again',
        SsidUnavailable(:final reason) => '${via.label}: $reason',
      };
}
