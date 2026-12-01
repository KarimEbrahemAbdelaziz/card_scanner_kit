import '../model/card_expiry.dart';
import '../model/card_number.dart';
import '../model/enums.dart';
import '../model/scanned_card.dart';

/// The voting state of one field.
final class FieldProgress<T extends Object> {
  /// Creates a field's progress.
  const FieldProgress({
    required this.threshold,
    this.value,
    this.votes = 0,
    this.confidence = 0,
    this.lockedAt,
  });

  /// The locked value, or the current leader, or null if nothing was read.
  final T? value;

  /// How many recent reads agree with [value].
  final int votes;

  /// How many agreeing reads lock the field.
  final int threshold;

  /// The average confidence of the reads that agree with [value].
  final double confidence;

  /// When the field locked, relative to the start of the scan.
  final Duration? lockedAt;

  /// Whether the field has locked.
  bool get isLocked => lockedAt != null;

  /// Whether anything has been read for the field yet.
  bool get isDetected => value != null;

  /// How close the field is to locking, from 0 to 1.
  double get fraction =>
      isLocked ? 1 : (votes / threshold).clamp(0, 1).toDouble();

  @override
  String toString() =>
      'FieldProgress(${isLocked ? 'locked' : '$votes/$threshold'})';
}

/// The voting state of a scan: one [FieldProgress] per field.
final class ScanProgress {
  /// Creates a scan's progress.
  const ScanProgress({
    required this.number,
    required this.expiry,
    required this.holderName,
    this.layout,
  });

  /// The card number.
  final FieldProgress<CardNumber> number;

  /// The expiry date.
  final FieldProgress<CardExpiry> expiry;

  /// The cardholder name.
  final FieldProgress<String> holderName;

  /// How the number's groups are arranged, once a number has been read.
  final CardNumberLayout? layout;

  /// The progress of [field].
  FieldProgress<Object> operator [](CardField field) => switch (field) {
    CardField.number => number,
    CardField.expiry => expiry,
    CardField.holderName => holderName,
  };

  /// Whether [field] has locked.
  bool isLocked(CardField field) => this[field].isLocked;

  /// When [field] locked, or null.
  Duration? lockedAt(CardField field) => this[field].lockedAt;

  /// Every locked field.
  Set<CardField> get lockedFields => {
    for (final field in CardField.values)
      if (isLocked(field)) field,
  };

  /// The locked fields as a card, or null until the number locks.
  ScannedCard? toScannedCard() {
    final digits = number.value;
    if (!number.isLocked || digits == null) return null;
    return ScannedCard(
      number: digits,
      layout: layout ?? CardNumberLayout.row,
      numberConfidence: number.confidence,
      expiry: expiry.isLocked ? expiry.value : null,
      expiryConfidence: expiry.isLocked ? expiry.confidence : null,
      holderName: holderName.isLocked ? holderName.value : null,
      holderNameConfidence: holderName.isLocked ? holderName.confidence : null,
    );
  }

  @override
  String toString() =>
      'ScanProgress(number: $number, expiry: $expiry, '
      'holderName: $holderName)';
}
