/// The Luhn (mod 10) checksum used by payment card numbers.
abstract final class Luhn {
  /// Whether [digits] passes the Luhn check.
  ///
  /// Returns false for an empty string or one with non-digit characters.
  static bool isValid(String digits) {
    if (digits.isEmpty) return false;
    final sum = _sum(digits, doubleFirst: false);
    return sum != null && sum % 10 == 0;
  }

  /// The check digit to append to [partial] to make it pass the Luhn check.
  ///
  /// Throws a [FormatException] if [partial] is empty or contains non-digits.
  static int checkDigit(String partial) {
    final sum = partial.isEmpty ? null : _sum(partial, doubleFirst: true);
    if (sum == null) {
      throw FormatException('Expected one or more digits', partial);
    }
    return (10 - sum % 10) % 10;
  }

  /// Sums the digits from the right, doubling every second one. Returns null
  /// for a non-digit character.
  static int? _sum(String digits, {required bool doubleFirst}) {
    var sum = 0;
    var double = doubleFirst;
    for (var i = digits.length - 1; i >= 0; i--) {
      final value = digits.codeUnitAt(i) - 0x30;
      if (value < 0 || value > 9) return null;
      if (double) {
        final doubled = value * 2;
        sum += doubled > 9 ? doubled - 9 : doubled;
      } else {
        sum += value;
      }
      double = !double;
    }
    return sum;
  }
}
