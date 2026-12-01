import '../brand/card_brand_registry.dart';
import '../model/enums.dart';
import '../ocr/ocr_line.dart';
import 'field_read.dart';

/// Everything a [FieldExtractor] may look at for one frame.
final class ParseContext {
  /// Creates a context. [now] defaults to the current time.
  ParseContext({
    required this.lines,
    this.brands = CardBrandRegistry.standard,
    this.validation = CardValidation.strict,
    DateTime? now,
    this.number,
  }) : now = now ?? DateTime.now();

  /// The recognized lines of the frame.
  final List<OcrLine> lines;

  /// Identifies card networks and their allowed lengths.
  final CardBrandRegistry brands;

  /// How strictly a card number must check out.
  final CardValidation validation;

  /// The reference time for judging whether an expiry date is plausible.
  final DateTime now;

  /// The card number found in this frame, once number extraction has run.
  ///
  /// The expiry and name extractors use it to skip the number's digits and
  /// to judge distances.
  final NumberRead? number;

  /// A copy of this context with [number] set.
  ParseContext withNumber(NumberRead? number) => ParseContext(
    lines: lines,
    brands: brands,
    validation: validation,
    now: now,
    number: number,
  );
}

/// Reads one field from a frame.
///
/// Implement this to replace one of the built-in extractors in a
/// `CardTextParser`.
// One method by design: extractors are strategies.
// ignore: one_member_abstracts
abstract interface class FieldExtractor<R extends FieldRead<Object>> {
  /// Returns the best read of the field in [context], or null if the frame
  /// doesn't show it.
  R? extract(ParseContext context);
}
