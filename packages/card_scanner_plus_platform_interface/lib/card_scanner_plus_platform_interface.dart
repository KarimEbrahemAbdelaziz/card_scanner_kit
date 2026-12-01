/// Platform contract for `card_scanner_plus`.
///
/// Defines what a native implementation provides: camera permission, a
/// preview texture, torch control, a stream of recognized text (text,
/// position and confidence per line) and still-image recognition.
///
/// Native code never parses card data. It only reports text; parsing lives in
/// `card_scanner_plus_core`. The wire protocol is plain method and event
/// channels, documented in this package's `PROTOCOL.md`.
library;

export 'src/card_scanner_platform.dart';
export 'src/method_channel_card_scanner.dart';
export 'src/types/card_scanner_exception.dart';
export 'src/types/normalized_box.dart';
export 'src/types/recognized_text.dart';
export 'src/types/scanner_config.dart';
export 'src/types/scanner_event.dart';
export 'src/types/scanner_permission_status.dart';
export 'src/types/scanner_preview.dart';
