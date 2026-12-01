import '../brand/card_brand.dart';
import 'card_expiry.dart';
import 'card_number.dart';
import 'enums.dart';

/// A card read by the scanner.
///
/// [toString] masks the number and the name, so a [ScannedCard] can be
/// logged safely.
final class ScannedCard {
  /// Creates a scanned card. Confidences run from 0 to 1.
  const ScannedCard({
    required this.number,
    required this.layout,
    required this.numberConfidence,
    this.expiry,
    this.holderName,
    this.expiryConfidence,
    this.holderNameConfidence,
  });

  /// The card number.
  final CardNumber number;

  /// The expiry date, if it was read.
  final CardExpiry? expiry;

  /// The cardholder name in upper case, if it was read.
  final String? holderName;

  /// How the number's digit groups were arranged on the card.
  final CardNumberLayout layout;

  /// How confident the scanner is in [number], from 0 to 1.
  final double numberConfidence;

  /// How confident the scanner is in [expiry], or null without one.
  final double? expiryConfidence;

  /// How confident the scanner is in [holderName], or null without one.
  final double? holderNameConfidence;

  /// The card network, from the number's prefix.
  CardBrand get brand => number.brand;

  @override
  bool operator ==(Object other) =>
      other is ScannedCard &&
      other.number == number &&
      other.expiry == expiry &&
      other.holderName == holderName &&
      other.layout == layout &&
      other.numberConfidence == numberConfidence &&
      other.expiryConfidence == expiryConfidence &&
      other.holderNameConfidence == holderNameConfidence;

  @override
  int get hashCode => Object.hash(
    number,
    expiry,
    holderName,
    layout,
    numberConfidence,
    expiryConfidence,
    holderNameConfidence,
  );

  @override
  String toString() {
    final name = holderName
        ?.split(' ')
        .map(
          (word) =>
              word.isEmpty ? word : '${word[0]}${'*' * (word.length - 1)}',
        )
        .join(' ');
    return 'ScannedCard(${brand.id} ${number.masked}, '
        'expiry: ${expiry ?? '-'}, name: ${name ?? '-'}, ${layout.name})';
  }
}
