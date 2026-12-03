# Changelog

## 1.0.1 (2026-12-03)

- **Breaking:** the widgets now use
  [`material_ui`](https://pub.dev/packages/material_ui) instead of
  `package:flutter/material.dart`. `CardScannerTheme` extends `material_ui`'s
  `ThemeExtension`, so an app still on `flutter/material.dart` can't put it in
  its `ThemeData`; pass it with `theme:` to `CardScanner.scan` or
  `CardScannerView` instead. Scanning itself works in either kind of app.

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
