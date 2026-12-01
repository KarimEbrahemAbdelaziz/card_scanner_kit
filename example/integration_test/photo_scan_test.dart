import 'dart:typed_data';

import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_example/photo/sample_card.dart';
import 'package:card_scanner_plus_example/photo/sample_card_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/card_images.dart';

/// Scans synthetic card photos through the real platform implementation:
/// ML Kit on Android, Vision on iOS. Runs on an emulator, a simulator or a
/// device:
///
/// ```sh
/// flutter test integration_test/photo_scan_test.dart -d <device>
/// ```
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 12);

  Future<ScannedCard> scan(Uint8List image) async {
    final outcome = await CardScanner.scanImage(image, now: now);
    expect(outcome, isA<CardScanSuccess>(), reason: '$outcome');
    return (outcome as CardScanSuccess).card;
  }

  testWidgets('reads a single-row card', (tester) async {
    final card = await scan(
      await CardImages.row(number: '4242 4242 4242 4242'),
    );
    expect(card.number.digits, '4242424242424242');
    expect(card.layout, CardNumberLayout.row);
    expect(card.brand, CardBrand.visa);
    expect(card.expiry, CardExpiry(8, 2029));
    expect(card.holderName, 'JANE DOE');
  });

  testWidgets('reads a single-column card with boxed groups', (tester) async {
    final card = await scan(
      await CardImages.column(groups: ['4000', '0566', '5566', '5556']),
    );
    expect(card.number.digits, '4000056655665556');
    expect(card.layout, CardNumberLayout.column);
    expect(card.expiry, CardExpiry(8, 2029));
    expect(card.holderName, 'JANE DOE');
  });

  testWidgets('reads a 2×2 card', (tester) async {
    final card = await scan(
      await CardImages.grid(groups: ['5555', '5555', '5555', '4444']),
    );
    expect(card.number.digits, '5555555555554444');
    expect(card.layout, CardNumberLayout.grid);
    expect(card.brand, CardBrand.mastercard);
  });

  testWidgets('reads an American Express number', (tester) async {
    final card = await scan(
      await CardImages.row(number: '3782 822463 10005', name: 'JOHN SMITH'),
    );
    expect(card.number.digits, '378282246310005');
    expect(card.brand, CardBrand.amex);
    expect(card.holderName, 'JOHN SMITH');
  });

  group('the example app\'s sample cards', () {
    for (final sample in SampleCard.all) {
      testWidgets('reads ${sample.title}', (tester) async {
        final card = await scan(await SampleCardPainter.render(sample));
        expect(card.number.digits, sample.digits);
        expect(card.layout, sample.layout);
        expect(card.expiry, CardExpiry.tryParse(sample.expiry));
        expect(card.holderName, sample.holderName);
      });
    }
  });

  testWidgets('reports a photo without a card', (tester) async {
    final outcome = await CardScanner.scanImage(
      await CardImages.noCard(),
      now: now,
    );
    expect(
      (outcome as CardScanFailure).error,
      isA<CardScanNotFound>().having((error) => error.missing, 'missing', {
        CardField.number,
      }),
    );
  });

  testWidgets('reports bytes that are not an image', (tester) async {
    final outcome = await CardScanner.scanImage(
      Uint8List.fromList(List.filled(64, 7)),
    );
    expect((outcome as CardScanFailure).error, isA<CardScanInvalidImage>());
  });
}
