import 'card_brand.dart';

/// A range of card number prefixes (issuer identification numbers).
///
/// Both ends are inclusive and must have the same number of digits, for
/// example `IinRange('2221', '2720')` for the Mastercard 2-series, or
/// `IinRange('4')` for every number that starts with 4.
final class IinRange {
  /// Creates a range from [start] to [end] (or just [start]).
  const IinRange(this.start, [String? end]) : end = end ?? start;

  /// The lowest prefix in the range.
  final String start;

  /// The highest prefix in the range.
  final String end;

  /// How many leading digits this range looks at.
  int get prefixLength => start.length;

  /// Whether [digits] starts with a prefix inside this range.
  bool matches(String digits) {
    if (digits.length < prefixLength) return false;
    final prefix = digits.substring(0, prefixLength);
    // Equal-length digit strings compare like the numbers they spell.
    return prefix.compareTo(start) >= 0 && prefix.compareTo(end) <= 0;
  }

  @override
  bool operator ==(Object other) =>
      other is IinRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() =>
      start == end ? 'IinRange($start)' : 'IinRange($start–$end)';
}

/// How to recognize one card network: its prefixes and allowed lengths.
final class CardBrandRule {
  /// Creates a rule.
  ///
  /// When several rules match a number, the one with the highest [priority]
  /// wins, then the one with the longest matching prefix, then the one listed
  /// first in the registry.
  const CardBrandRule({
    required this.brand,
    required this.ranges,
    required this.lengths,
    this.priority = 0,
  });

  /// The network this rule identifies.
  final CardBrand brand;

  /// The prefixes that belong to the network.
  final List<IinRange> ranges;

  /// The card number lengths the network issues.
  final Set<int> lengths;

  /// Breaks ties between overlapping rules. Mada uses a higher priority so it
  /// wins over Visa and Mastercard on co-badged cards.
  final int priority;

  /// The length of the longest prefix of [digits] that this rule matches, or
  /// null if it matches none.
  int? matchedPrefixLength(String digits) {
    int? best;
    for (final range in ranges) {
      if (range.matches(digits) &&
          (best == null || range.prefixLength > best)) {
        best = range.prefixLength;
      }
    }
    return best;
  }

  /// Whether the network issues numbers with [length] digits.
  bool allowsLength(int length) => lengths.contains(length);

  @override
  String toString() =>
      'CardBrandRule(${brand.id}, ${ranges.length} ranges, lengths $lengths)';
}
