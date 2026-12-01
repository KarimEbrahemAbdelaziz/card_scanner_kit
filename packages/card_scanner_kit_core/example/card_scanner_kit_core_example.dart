// Parses the text a recognizer found on a card, without Flutter.
//
// Run with: dart run example/card_scanner_kit_core_example.dart
// ignore_for_file: avoid_print

import 'package:card_scanner_kit_core/card_scanner_kit_core.dart';

void main() {
  // Lines as a text recognizer reports them: the text and its box,
  // normalized to the upright image with a top-left origin.
  const lines = [
    OcrLine(
      '4242 4242 4242 4242',
      NormalizedRect(left: 0.1, top: 0.5, width: 0.8, height: 0.08),
    ),
    OcrLine(
      'VALID THRU 08/29',
      NormalizedRect(left: 0.4, top: 0.65, width: 0.3, height: 0.03),
    ),
    OcrLine(
      'JANE DOE',
      NormalizedRect(left: 0.1, top: 0.78, width: 0.3, height: 0.05),
    ),
  ];

  final result = const CardTextParser().parse(lines, now: DateTime(2026, 12));
  final card = result.toScannedCard();
  if (card == null) {
    print('No card number found.');
    return;
  }
  print('Number: ${card.number.masked}'); // •••• •••• •••• 4242
  print('Brand:  ${card.brand.displayName}'); // Visa
  print('Layout: ${card.layout.name}'); // row
  print('Expiry: ${card.expiry}'); // 08/29
  print('Name:   ${card.holderName}'); // JANE DOE

  // Live scanning votes across frames before trusting a field.
  final aggregator = CardScanAggregator();
  ScanProgress? progress;
  for (var frame = 0; frame < 5; frame++) {
    progress = aggregator.add(result, at: Duration(milliseconds: frame * 100));
  }
  print('Locked fields: ${progress!.lockedFields.map((f) => f.name)}');
}
