# Changelog

## 1.0.0 (2026-12-01)

First public release. The contract between Dart and the native implementations.

- `CardScannerPlatform` (permission, session control, events, still images)
  with `plugin_platform_interface` verification.
- `MethodChannelCardScanner` over plain method and event channels, with
  hand-written message classes: `ScannerConfig`, `ScannerPreview`,
  `RecognizedTextFrame`, `RecognizedTextLine`, `NormalizedBox`,
  `ScannerEvent` and `CardScannerException`.
- `PROTOCOL.md`: the v1 wire contract for the Swift and Kotlin sides.
- `FakeCardScannerPlatform` in `testing.dart`.
- Contract tests for every message, error code and event.
