import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:flutter/foundation.dart';

import 'card_scan_error.dart';

/// How a scan ended: what `CardScanner.scan` and `CardScanner.scanImage`
/// return.
///
/// ```dart
/// switch (await CardScanner.scan(context)) {
///   case CardScanSuccess(:final card):
///     print(card.number.masked);
///   case CardScanCancelled():
///     break;
///   case CardScanFailure(:final error):
///     print(error);
/// }
/// ```
@immutable
sealed class CardScanOutcome {
  const CardScanOutcome();
}

/// A card was read.
final class CardScanSuccess extends CardScanOutcome {
  /// Creates the outcome.
  const CardScanSuccess(this.card);

  /// The card.
  final ScannedCard card;

  @override
  bool operator ==(Object other) =>
      other is CardScanSuccess && other.card == card;

  @override
  int get hashCode => card.hashCode;

  @override
  String toString() => 'CardScanSuccess($card)';
}

/// The user closed the scanner before a card was read.
final class CardScanCancelled extends CardScanOutcome {
  /// Creates the outcome.
  const CardScanCancelled();

  @override
  bool operator ==(Object other) => other is CardScanCancelled;

  @override
  int get hashCode => (CardScanCancelled).hashCode;

  @override
  String toString() => 'CardScanCancelled()';
}

/// The scan failed, or the user closed the scanner while it showed a
/// failure.
final class CardScanFailure extends CardScanOutcome {
  /// Creates the outcome.
  const CardScanFailure(this.error);

  /// Why the scan failed.
  final CardScanError error;

  @override
  String toString() => 'CardScanFailure($error)';
}
