/// How the digit groups of a card number are arranged on the card.
enum CardNumberLayout {
  /// One row, for example `#### #### #### ####`, or an unspaced run.
  row,

  /// One column of stacked groups, often boxed. Common on the back of
  /// Mada cards.
  column,

  /// Two rows of two groups.
  grid,
}

/// The fields a scan can read.
enum CardField {
  /// The card number.
  number,

  /// The expiry date.
  expiry,

  /// The cardholder name.
  holderName,
}

/// How strictly a card number must check out before it is accepted.
enum CardValidation {
  /// The number must pass the Luhn check and have a length its network
  /// issues. This is the default.
  strict,

  /// The Luhn check is skipped, but the digits must be printed in a known
  /// grouping (such as 4-4-4-4) and more frames must agree before the number
  /// locks. Use it for test cards and cards with non-standard numbers.
  lenient,
}
