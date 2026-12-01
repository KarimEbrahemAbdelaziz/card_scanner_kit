# Changelog

## 0.1.0-dev

- **Milestone 2: the platform contract.**
  - `CardScannerPlatform` (permission, session control, events, still
    images) with `plugin_platform_interface` verification.
  - `MethodChannelCardScanner` over plain method and event channels, with
    hand-written message classes: `ScannerConfig`, `ScannerPreview`,
    `RecognizedTextFrame`, `RecognizedTextLine`, `NormalizedBox`,
    `ScannerEvent` and `CardScannerException`.
  - `PROTOCOL.md`: the wire contract for the Swift and Kotlin sides.
  - `FakeCardScannerPlatform` in `testing.dart`.
  - Contract tests for every message, error code and event.
- **Milestone 0:** package scaffold.
