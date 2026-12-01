import '../brand/card_brand.dart';
import '../brand/card_brand_registry.dart';
import '../brand/luhn.dart';

/// A payment card number.
///
/// [toString] masks every digit but the last four, so a [CardNumber] can be
/// logged safely. Read [digits] or [formatted] only when you need the full
/// number.
final class CardNumber {
  /// Creates a number from 12 to 19 digits.
  ///
  /// Spaces and dashes are ignored. The [brand] is looked up in [registry].
  /// Throws a [FormatException] for any other character or length.
  factory CardNumber(
    String input, {
    CardBrandRegistry registry = CardBrandRegistry.standard,
  }) {
    final number = tryParse(input, registry: registry);
    if (number == null) {
      throw const FormatException(
        'Expected 12 to 19 digits, optionally separated by spaces or dashes',
      );
    }
    return number;
  }

  const CardNumber._(this.digits, this.brand);

  /// Like the default constructor, but returns null instead of throwing.
  static CardNumber? tryParse(
    String input, {
    CardBrandRegistry registry = CardBrandRegistry.standard,
  }) {
    final digits = input.replaceAll(_separators, '');
    if (!_digitsOnly.hasMatch(digits)) return null;
    if (digits.length < 12 || digits.length > 19) return null;
    return CardNumber._(digits, registry.brandOf(digits));
  }

  static final _separators = RegExp(r'[\s-]');
  static final _digitsOnly = RegExp(r'^[0-9]+$');

  /// The number as a plain string of digits.
  final String digits;

  /// The network, from the number's prefix.
  final CardBrand brand;

  /// How many digits the number has.
  int get length => digits.length;

  /// The last four digits.
  String get last4 => digits.substring(digits.length - 4);

  /// Whether the number passes the Luhn check.
  bool get isLuhnValid => Luhn.isValid(digits);

  /// The group sizes cards print for this length, for example 4-4-4-4 for 16
  /// digits and 4-6-5 for 15 (American Express).
  List<int> get grouping => groupingForLength(length);

  /// The digits in their printed groups, for example `[4242, 4242, …]`.
  List<String> get groups {
    var start = 0;
    return [
      for (final size in grouping) digits.substring(start, start += size),
    ];
  }

  /// The number in printed groups, for example `4242 4242 4242 4242`.
  String get formatted => groups.join(' ');

  /// The number with all but the last four digits hidden, for example
  /// `•••• •••• •••• 4242`.
  String get masked {
    final hidden = digits.length - 4;
    var index = 0;
    return groups
        .map(
          (group) => String.fromCharCodes(
            group.codeUnits.map((unit) => index++ < hidden ? 0x2022 : unit),
          ),
        )
        .join(' ');
  }

  /// The printed group sizes for a number with [length] digits.
  static List<int> groupingForLength(int length) => switch (length) {
    15 => const [4, 6, 5],
    14 => const [4, 6, 4],
    13 => const [4, 4, 5],
    12 => const [4, 4, 4],
    _ => [for (var left = length; left > 0; left -= 4) left >= 4 ? 4 : left],
  };

  @override
  bool operator ==(Object other) =>
      other is CardNumber && other.digits == digits;

  @override
  int get hashCode => digits.hashCode;

  /// The [masked] number, so logs never contain the full number.
  @override
  String toString() => masked;
}
