# Changelog

## 0.1.0-dev

- **Milestone 4: the app-facing API.**
  - `CardScanner.scan` (full-screen `CardScannerPage`) and
    `CardScanner.scanImage` (photos), returning a sealed `CardScanOutcome`.
  - `CardScannerController`: permission, camera session, voting, timeout,
    torch, pause and resume, reset, expired-card check, haptics. Its value is
    a sealed `CardScanState`.
  - `CardScannerView` with a replaceable overlay, and the default
    `CardScannerOverlay`: card frame with animated corners, hint, field
    chips, failure explanations with actions. Announces confirmed fields to
    screen readers; restarts after the user allows camera access in Settings.
  - `CardScanOptions`, sealed `CardScanError`, `CardScannerTheme`
    (a `ThemeExtension`), `CardScannerStrings`, `PreviewGeometry`.
  - Re-exports the platform types apps need (`ScannerPreview`,
    `NormalizedBox`, `RecognizedTextFrame`, …).
  - Unit, widget and golden tests.
- **Milestone 3:** `ScanSession`, the frame-to-card pipeline.
- **Milestone 0:** package scaffold.
