import 'card_brand.dart';
import 'card_brand_rule.dart';
import 'mada_bins.dart';

/// Lengths a number may have when its brand is unknown.
const Set<int> _unknownBrandLengths = {13, 14, 15, 16, 17, 18, 19};

/// The rules behind [CardBrandRegistry.standard].
const List<CardBrandRule> standardCardBrandRules = [
  CardBrandRule(
    brand: CardBrand.mada,
    ranges: madaBins,
    lengths: {16},
    priority: 10,
  ),
  CardBrandRule(
    brand: CardBrand.amex,
    ranges: [IinRange('34'), IinRange('37')],
    lengths: {15},
  ),
  CardBrandRule(
    brand: CardBrand.dinersClub,
    ranges: [
      IinRange('300', '305'),
      IinRange('3095'),
      IinRange('36'),
      IinRange('38', '39'),
    ],
    lengths: {14, 15, 16, 17, 18, 19},
  ),
  CardBrandRule(
    brand: CardBrand.jcb,
    ranges: [IinRange('3528', '3589')],
    lengths: {16, 17, 18, 19},
  ),
  CardBrandRule(
    brand: CardBrand.discover,
    ranges: [IinRange('6011'), IinRange('644', '649'), IinRange('65')],
    lengths: {16, 17, 18, 19},
  ),
  CardBrandRule(
    brand: CardBrand.unionPay,
    ranges: [IinRange('62'), IinRange('8100', '8171')],
    lengths: {16, 17, 18, 19},
  ),
  CardBrandRule(
    brand: CardBrand.mastercard,
    ranges: [IinRange('51', '55'), IinRange('2221', '2720')],
    lengths: {16},
  ),
  CardBrandRule(
    brand: CardBrand.visa,
    ranges: [IinRange('4')],
    lengths: {13, 16, 19},
  ),
  CardBrandRule(
    brand: CardBrand.maestro,
    ranges: [
      IinRange('50'),
      IinRange('56', '58'),
      IinRange('6304'),
      IinRange('6390'),
      IinRange('67'),
    ],
    lengths: {12, 13, 14, 15, 16, 17, 18, 19},
  ),
];

/// Identifies a card's network from its number.
///
/// Start from [standard] and add or replace networks with [extend] and
/// [without]:
///
/// ```dart
/// final registry = CardBrandRegistry.standard.extend([
///   CardBrandRule(
///     brand: CardBrand.mada,
///     ranges: [IinRange('999999')], // a newly issued Mada BIN
///     lengths: {16},
///     priority: 10,
///   ),
/// ]);
/// ```
final class CardBrandRegistry {
  /// Creates a registry from an ordered list of rules.
  const CardBrandRegistry(this.rules);

  /// Visa, Mastercard (with the 2-series), American Express, Discover, JCB,
  /// Diners Club, UnionPay, Maestro and Mada.
  static const CardBrandRegistry standard = CardBrandRegistry(
    standardCardBrandRules,
  );

  /// The rules, in precedence order for ties.
  final List<CardBrandRule> rules;

  /// The rule that best matches [digits], or null if none matches.
  ///
  /// The highest priority wins, then the longest matching prefix, then the
  /// rule listed first.
  CardBrandRule? ruleFor(String digits) {
    CardBrandRule? best;
    var bestPrefix = 0;
    for (final rule in rules) {
      final prefix = rule.matchedPrefixLength(digits);
      if (prefix == null) continue;
      if (best == null ||
          rule.priority > best.priority ||
          (rule.priority == best.priority && prefix > bestPrefix)) {
        best = rule;
        bestPrefix = prefix;
      }
    }
    return best;
  }

  /// The network of [digits], or [CardBrand.unknown].
  CardBrand brandOf(String digits) =>
      ruleFor(digits)?.brand ?? CardBrand.unknown;

  /// Whether [digits] has a length its network issues.
  ///
  /// Numbers from an unknown network may have 13 to 19 digits.
  bool allowsLength(String digits) =>
      ruleFor(digits)?.allowsLength(digits.length) ??
      _unknownBrandLengths.contains(digits.length);

  /// A registry where [extraRules] take precedence over the current rules
  /// when priorities and prefix lengths tie.
  CardBrandRegistry extend(Iterable<CardBrandRule> extraRules) =>
      CardBrandRegistry([...extraRules, ...rules]);

  /// A registry without any rule for [brand].
  CardBrandRegistry without(CardBrand brand) => CardBrandRegistry([
    for (final rule in rules)
      if (rule.brand != brand) rule,
  ]);
}
