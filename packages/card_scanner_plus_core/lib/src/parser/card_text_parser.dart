import '../brand/card_brand_registry.dart';
import '../expiry/expiry_extractor.dart';
import '../model/card_expiry.dart';
import '../model/enums.dart';
import '../model/scanned_card.dart';
import '../name/holder_name_extractor.dart';
import '../number/card_number_extractor.dart';
import '../ocr/ocr_line.dart';
import 'field_read.dart';
import 'parse_context.dart';

/// What [CardTextParser] found in one frame.
final class CardParseResult {
  /// Creates a result.
  const CardParseResult({this.number, this.expiry, this.holderName});

  /// The card number, if one was found.
  final NumberRead? number;

  /// The expiry date, if one was found.
  final FieldRead<CardExpiry>? expiry;

  /// The cardholder name, if one was found.
  final FieldRead<String>? holderName;

  /// Whether nothing was found.
  bool get isEmpty => number == null && expiry == null && holderName == null;

  /// The fields as a card, or null without a number.
  ///
  /// A single frame can be misread. For live scanning, feed results to a
  /// `CardScanAggregator`, which waits until several frames agree.
  ScannedCard? toScannedCard() {
    final number = this.number;
    if (number == null) return null;
    return ScannedCard(
      number: number.value,
      layout: number.layout,
      numberConfidence: number.confidence,
      expiry: expiry?.value,
      expiryConfidence: expiry?.confidence,
      holderName: holderName?.value,
      holderNameConfidence: holderName?.confidence,
    );
  }

  @override
  String toString() =>
      'CardParseResult(number: $number, expiry: $expiry, '
      'holderName: ${holderName == null ? '-' : 'found'})';
}

/// Turns the recognized lines of one frame into card fields.
///
/// ```dart
/// final result = const CardTextParser().parse(lines);
/// print(result.number?.value.masked); // •••• •••• •••• 4242
/// ```
///
/// The number is extracted first, so the expiry and name extractors can skip
/// its digits and judge distances from it. Each extractor can be replaced.
final class CardTextParser {
  /// Creates a parser.
  const CardTextParser({
    this.brands = CardBrandRegistry.standard,
    this.validation = CardValidation.strict,
    this.numberExtractor = const CardNumberExtractor(),
    this.expiryExtractor = const ExpiryExtractor(),
    this.holderNameExtractor = const HolderNameExtractor(),
  });

  /// Identifies card networks and their allowed lengths.
  final CardBrandRegistry brands;

  /// How strictly a card number must check out.
  final CardValidation validation;

  /// Finds the card number.
  final FieldExtractor<NumberRead> numberExtractor;

  /// Finds the expiry date.
  final FieldExtractor<FieldRead<CardExpiry>> expiryExtractor;

  /// Finds the cardholder name.
  final FieldExtractor<FieldRead<String>> holderNameExtractor;

  /// Parses the lines of one frame. [now] (default: the current time) is
  /// used to judge whether an expiry date is plausible.
  CardParseResult parse(List<OcrLine> lines, {DateTime? now}) {
    var context = ParseContext(
      lines: lines,
      brands: brands,
      validation: validation,
      now: now,
    );
    final number = numberExtractor.extract(context);
    context = context.withNumber(number);
    return CardParseResult(
      number: number,
      expiry: expiryExtractor.extract(context),
      holderName: holderNameExtractor.extract(context),
    );
  }
}
