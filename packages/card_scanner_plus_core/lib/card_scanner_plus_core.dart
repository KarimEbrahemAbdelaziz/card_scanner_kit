/// Pure-Dart card text parsing for `card_scanner_plus`.
///
/// Turns recognized text lines (with their positions on the card) into a
/// validated card: number, expiry date, cardholder name and brand. Supports
/// single-row, single-column (four stacked groups) and 2×2 number layouts.
///
/// This package has no Flutter dependency, so it can be tested with
/// `dart test` and reused anywhere Dart runs.
library;

export 'src/brand/card_brand.dart';
export 'src/brand/card_brand_registry.dart';
export 'src/brand/card_brand_rule.dart';
export 'src/brand/luhn.dart';
export 'src/brand/mada_bins.dart';
export 'src/geometry/normalized_rect.dart';
export 'src/model/card_expiry.dart';
export 'src/model/card_number.dart';
export 'src/model/enums.dart';
export 'src/model/scanned_card.dart';
export 'src/ocr/ocr_frame.dart';
export 'src/ocr/ocr_line.dart';
