# Changelog

## 1.0.0 (2026-12-01)

First public release. The package apps depend on.

- `CardScanner.scan`: the full-screen `CardScannerPage`, returning a sealed
  `CardScanOutcome` (success, cancelled, failure).
- `CardScanner.scanImage`: cards from photos.
- `CardScannerController`: permission, camera session, voting, timeout,
  torch, pause and resume, reset, expired-card check, haptics. Its value is
  a sealed `CardScanState`.
- `CardScannerView` with a replaceable overlay, and the default
  `CardScannerOverlay`: card frame with animated corners, hint, field chips,
  failure explanations with actions, screen-reader announcements, and a
  restart after the user allows camera access in Settings.
- `CardScanOptions`, sealed `CardScanError`, `CardScannerTheme` (a
  `ThemeExtension`), `CardScannerStrings`, `PreviewGeometry` and
  `ScanSession`.
- Unit, widget and golden tests.
