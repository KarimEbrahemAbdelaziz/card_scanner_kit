/// A card network, such as Visa or Mada.
///
/// This is an open set rather than an enum, so apps can add networks through
/// a custom `CardBrandRule`. Two brands are equal when their [id]s are equal.
final class CardBrand {
  /// Creates a brand. Use a short, lowercase, stable [id].
  const CardBrand(this.id, this.displayName);

  /// Visa.
  static const visa = CardBrand('visa', 'Visa');

  /// Mastercard, including the 2-series range.
  static const mastercard = CardBrand('mastercard', 'Mastercard');

  /// American Express.
  static const amex = CardBrand('amex', 'American Express');

  /// Discover.
  static const discover = CardBrand('discover', 'Discover');

  /// JCB.
  static const jcb = CardBrand('jcb', 'JCB');

  /// Diners Club.
  static const dinersClub = CardBrand('diners', 'Diners Club');

  /// UnionPay.
  static const unionPay = CardBrand('unionpay', 'UnionPay');

  /// Maestro.
  static const maestro = CardBrand('maestro', 'Maestro');

  /// Mada, the Saudi national debit network. Mada cards are often
  /// co-badged with Visa or Mastercard; Mada takes precedence.
  static const mada = CardBrand('mada', 'mada');

  /// A number whose prefix matches no known network.
  static const unknown = CardBrand('unknown', 'Unknown');

  /// Every brand built into the standard registry.
  static const List<CardBrand> builtIn = [
    visa,
    mastercard,
    amex,
    discover,
    jcb,
    dinersClub,
    unionPay,
    maestro,
    mada,
  ];

  /// A stable identifier, such as `visa` or `mada`.
  final String id;

  /// A human-readable name, such as `American Express`.
  final String displayName;

  /// Whether this is a recognized network rather than [unknown].
  bool get isKnown => this != unknown;

  @override
  bool operator ==(Object other) => other is CardBrand && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CardBrand.$id';
}
