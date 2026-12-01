import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CardScanError map(ScannerErrorCode code, [String? message]) =>
      CardScanError.fromPlatform(CardScannerException(code, message));

  test('maps every platform error code', () {
    expect(
      map(ScannerErrorCode.permissionDenied),
      isA<CardScanPermissionDenied>(),
    );
    expect(
      map(ScannerErrorCode.permissionRestricted),
      isA<CardScanPermissionRestricted>(),
    );
    expect(
      map(ScannerErrorCode.cameraUnavailable),
      isA<CardScanCameraUnavailable>(),
    );
    expect(map(ScannerErrorCode.unsupported), isA<CardScanUnsupported>());
    expect(map(ScannerErrorCode.invalidImage), isA<CardScanInvalidImage>());
    for (final code in [
      ScannerErrorCode.notStarted,
      ScannerErrorCode.recognitionFailed,
      ScannerErrorCode.unknown,
    ]) {
      expect(map(code), isA<CardScanUnknownError>(), reason: code.name);
    }
  });

  test('keeps the platform message and cause', () {
    final error = map(ScannerErrorCode.recognitionFailed, 'Vision failed');
    expect(error.message, 'Vision failed');
    expect((error as CardScanUnknownError).cause, isA<CardScannerException>());
    expect(error.toString(), 'unknown: Vision failed');
    expect(
      map(ScannerErrorCode.unknown).message,
      'unknown',
      reason: 'falls back to the code',
    );
  });

  test('describes itself for logs without card data', () {
    final card = ScannedCard(
      number: CardNumber('4242 4242 4242 4242'),
      expiry: CardExpiry(8, 2024),
      layout: CardNumberLayout.row,
      numberConfidence: 1,
    );
    expect(
      const CardScanPermissionDenied(permanently: true).toString(),
      'permissionPermanentlyDenied',
    );
    expect(const CardScanPermissionDenied().toString(), 'permissionDenied');
    expect(
      const CardScanTimeout(Duration(seconds: 3)).toString(),
      'timeout after 3000 ms',
    );
    expect(CardScanCardExpired(card).toString(), 'cardExpired: 08/24');
    expect(
      const CardScanNotFound({CardField.number}).toString(),
      'notFound: (number)',
    );
    expect(
      const CardScanCameraUnavailable('busy').toString(),
      contains('busy'),
    );
  });

  test('outcomes compare by value', () {
    final card = ScannedCard(
      number: CardNumber('4242424242424242'),
      layout: CardNumberLayout.row,
      numberConfidence: 1,
    );
    expect(CardScanSuccess(card), CardScanSuccess(card));
    expect(const CardScanCancelled(), const CardScanCancelled());
    expect(CardScanSuccess(card).toString(), contains('4242'));
    expect(CardScanSuccess(card).toString(), isNot(contains('42424242')));
    expect(
      const CardScanFailure(CardScanUnsupported()).toString(),
      'CardScanFailure(unsupported)',
    );
  });
}
