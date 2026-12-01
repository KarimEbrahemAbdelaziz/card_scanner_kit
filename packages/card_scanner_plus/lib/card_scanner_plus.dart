/// On-device payment card scanning for Flutter.
///
/// This is the only package an app depends on. `CardScannerController` runs
/// a scan: camera permission, the camera session, frame voting and
/// completion. The widgets built on it follow.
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
