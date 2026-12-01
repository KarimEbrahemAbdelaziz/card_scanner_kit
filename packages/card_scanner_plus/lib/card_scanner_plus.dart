/// On-device payment card scanning for Flutter.
///
/// This is the only package an app depends on. It will expose three
/// integration levels:
///
/// 1. `CardScanner.scan(context)`: a ready-made full-screen scanner.
/// 2. `CardScannerView` + `CardScannerController`: the scanner inside your
///    own screen, with a custom overlay.
/// 3. `CardScanner.scanImage(bytes)`: still-image scanning with no UI.
///
/// The widgets and controller land in milestone 4 (see
/// `docs/ARCHITECTURE.md`). `ScanSession`, the frame-to-card pipeline they
/// build on, is available now.
library;

export 'package:card_scanner_plus_core/card_scanner_plus_core.dart';

export 'src/application/scan_session.dart';
