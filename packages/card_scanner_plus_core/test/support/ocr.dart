import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';

/// A recognized line at `[left, top, width, height]`.
OcrLine line(
  String text,
  double left,
  double top,
  double width,
  double height, {
  double confidence = 0.95,
}) => OcrLine(
  text,
  NormalizedRect(left: left, top: top, width: width, height: height),
  confidence: confidence,
);

/// Lines for a column of [groups], one per line, starting at [top].
List<OcrLine> column(
  List<String> groups, {
  double left = 0.08,
  double top = 0.25,
  double width = 0.2,
  double height = 0.07,
  double gap = 0.035,
}) => [
  for (var i = 0; i < groups.length; i++)
    line(groups[i], left, top + i * (height + gap), width, height),
];

/// A fixed reference time for expiry plausibility.
final DateTime referenceNow = DateTime(2026, 12);

/// Parses [lines] with the default parser at [referenceNow].
CardParseResult parse(
  List<OcrLine> lines, {
  CardValidation validation = CardValidation.strict,
}) => CardTextParser(validation: validation).parse(lines, now: referenceNow);
