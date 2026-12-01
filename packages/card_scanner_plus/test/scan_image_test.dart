import 'dart:typed_data';

import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  late FakeCardScannerPlatform fake;
  final bytes = Uint8List.fromList([1, 2, 3]);
  final now = DateTime(2026, 12);

  setUp(() => fake = installFakePlatform());

  test('reads a card from a photo', () async {
    fake.imageResult = RecognizedTextFrame(lines: cardFront);
    final outcome = await CardScanner.scanImage(bytes, now: now);
    final card = (outcome as CardScanSuccess).card;
    expect(card.number.last4, '4242');
    expect(card.expiry, CardExpiry(8, 2029));
    expect(card.holderName, 'JANE DOE');
    expect(fake.lastImage, bytes);
    expect(fake.calls, ['recognizeImage'], reason: 'no camera, no permission');
  });

  test('reports a photo without a card number', () async {
    final outcome = await CardScanner.scanImage(bytes, now: now);
    final error = (outcome as CardScanFailure).error as CardScanNotFound;
    expect(error.missing, {CardField.number});
  });

  test('reports missing required fields', () async {
    fake.imageResult = RecognizedTextFrame(lines: numberOnly);
    final outcome = await CardScanner.scanImage(
      bytes,
      options: const CardScanOptions(
        requiredFields: {CardField.expiry, CardField.holderName},
      ),
      now: now,
    );
    final error = (outcome as CardScanFailure).error as CardScanNotFound;
    expect(error.missing, {CardField.expiry, CardField.holderName});
  });

  test('reports an image the platform cannot decode', () async {
    fake.imageError = const CardScannerException(
      ScannerErrorCode.invalidImage,
      'Not an image',
    );
    final outcome = await CardScanner.scanImage(bytes, now: now);
    expect((outcome as CardScanFailure).error, isA<CardScanInvalidImage>());
  });

  test('rejects an expired card only when asked to', () async {
    fake.imageResult = RecognizedTextFrame(lines: cardFront);
    final later = DateTime(2030);
    expect(
      await CardScanner.scanImage(bytes, now: later),
      isA<CardScanSuccess>(),
    );
    final outcome = await CardScanner.scanImage(
      bytes,
      options: const CardScanOptions(acceptExpired: false),
      now: later,
    );
    expect((outcome as CardScanFailure).error, isA<CardScanCardExpired>());
  });
}
