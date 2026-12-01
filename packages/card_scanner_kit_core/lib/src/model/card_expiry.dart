/// A card's expiry month.
///
/// A card is valid through the last day of its expiry month.
final class CardExpiry implements Comparable<CardExpiry> {
  /// Creates an expiry date.
  ///
  /// [month] runs from 1 to 12. [year] is either four digits (2000–2099) or
  /// two digits, which are read as 20YY. Throws an [ArgumentError] otherwise.
  factory CardExpiry(int month, int year) {
    final expiry = _create(month, year);
    if (expiry == null) {
      throw ArgumentError('Invalid expiry month $month or year $year');
    }
    return expiry;
  }

  const CardExpiry._(this.month, this.year);

  /// Parses `MM/YY`, `MM/YYYY`, `MM-YY` or `MMYY`. Returns null otherwise.
  static CardExpiry? tryParse(String input) {
    final match = _pattern.firstMatch(input.trim());
    if (match == null) return null;
    return _create(int.parse(match[1]!), int.parse(match[2]!));
  }

  static final _pattern = RegExp(r'^(\d{2})\s*[/\-]?\s*(\d{4}|\d{2})$');

  static CardExpiry? _create(int month, int year) {
    final fullYear = year < 100 ? 2000 + year : year;
    if (month < 1 || month > 12 || year < 0) return null;
    if (fullYear < 2000 || fullYear > 2099) return null;
    return CardExpiry._(month, fullYear);
  }

  /// The month, from 1 to 12.
  final int month;

  /// The four-digit year.
  final int year;

  /// The expiry as printed on cards, for example `08/29`.
  String get formatted =>
      '${month.toString().padLeft(2, '0')}/'
      '${(year % 100).toString().padLeft(2, '0')}';

  /// Whether the card has expired at [now] (default: the current time).
  bool isExpired({DateTime? now}) {
    final at = now ?? DateTime.now();
    return !DateTime(at.year, at.month).isBefore(DateTime(year, month + 1));
  }

  @override
  int compareTo(CardExpiry other) =>
      year != other.year ? year - other.year : month - other.month;

  @override
  bool operator ==(Object other) =>
      other is CardExpiry && other.month == month && other.year == year;

  @override
  int get hashCode => Object.hash(month, year);

  @override
  String toString() => formatted;
}
