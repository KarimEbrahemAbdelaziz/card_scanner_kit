/// On-device payment card scanning for Flutter.
///
/// This is the only package an app depends on. It offers three integration
/// levels:
///
/// 1. `CardScanner.scan`: a ready-made full-screen scanner.
/// 2. `CardScannerView` with a `CardScannerController`: the scanner inside
///    your own screen, with the default or a custom overlay.
/// 3. `CardScanner.scanImage`: reading a card from a photo, with no UI. Or
///    parse recognized text yourself with `CardTextParser`.
///
/// The default UI is styled with `CardScannerTheme` and worded with
/// `CardScannerStrings`.
library;

export 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
export 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart'
    show
        CameraResolution,
        NormalizedBox,
        RecognitionMode,
        RecognizedTextFrame,
        RecognizedTextLine,
        ScannerPreview;

export 'src/application/card_scan_error.dart';
export 'src/application/card_scan_options.dart';
export 'src/application/card_scan_outcome.dart';
export 'src/application/card_scan_state.dart';
export 'src/application/card_scanner_controller.dart';
export 'src/application/scan_session.dart';
export 'src/card_scanner.dart';
export 'src/presentation/card_scanner_overlay.dart';
export 'src/presentation/card_scanner_page.dart';
export 'src/presentation/card_scanner_strings.dart';
export 'src/presentation/card_scanner_theme.dart' show CardScannerTheme;
export 'src/presentation/card_scanner_view.dart';
export 'src/presentation/preview_geometry.dart';
