import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:flutter/foundation.dart';

import '../card_scanner_strings.dart';

/// What the scan has read for one field so far.
@immutable
final class FieldReading {
  /// Creates a reading.
  const FieldReading(this.field, {this.text, this.spoken, this.locked = false});

  /// The readings of [fields] in [progress].
  static List<FieldReading> fromProgress(
    ScanProgress progress,
    List<CardField> fields,
    CardScannerStrings strings,
  ) => [
    for (final field in fields)
      switch (field) {
        CardField.number => _number(
          progress.number.value,
          strings,
          locked: progress.number.isLocked,
        ),
        CardField.expiry => FieldReading(
          field,
          text: progress.expiry.value?.formatted,
          locked: progress.expiry.isLocked,
        ),
        CardField.holderName => FieldReading(
          field,
          text: progress.holderName.value,
          locked: progress.holderName.isLocked,
        ),
      },
  ];

  /// The readings of [fields] on a scanned [card]. Fields the card lacks
  /// read as not found.
  static List<FieldReading> fromCard(
    ScannedCard card,
    List<CardField> fields,
    CardScannerStrings strings,
  ) => [
    for (final field in fields)
      switch (field) {
        CardField.number => _number(card.number, strings, locked: true),
        CardField.expiry => FieldReading(
          field,
          text: card.expiry?.formatted,
          locked: card.expiry != null,
        ),
        CardField.holderName => FieldReading(
          field,
          text: card.holderName,
          locked: card.holderName != null,
        ),
      },
  ];

  static FieldReading _number(
    CardNumber? number,
    CardScannerStrings strings, {
    required bool locked,
  }) => FieldReading(
    CardField.number,
    text: number == null ? null : '•••• ${number.last4}',
    spoken: number == null
        ? null
        : '${strings.numberEnding} ${number.last4.split('').join(' ')}',
    locked: locked,
  );

  /// The field.
  final CardField field;

  /// What was read, safe to show (the number shows only its last four
  /// digits), or null if nothing was read yet.
  final String? text;

  /// What screen readers say for [text], when it differs.
  final String? spoken;

  /// Whether the field is confirmed.
  final bool locked;

  @override
  bool operator ==(Object other) =>
      other is FieldReading &&
      other.field == field &&
      other.text == text &&
      other.spoken == spoken &&
      other.locked == locked;

  @override
  int get hashCode => Object.hash(field, text, spoken, locked);
}
