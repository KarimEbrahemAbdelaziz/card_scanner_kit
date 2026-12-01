import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Implements implements CardScannerPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Partial extends CardScannerPlatform {}

void main() {
  test('defaults to the method channel implementation', () {
    expect(CardScannerPlatform.instance, isA<MethodChannelCardScanner>());
  });

  test('accepts an implementation that extends it', () {
    final original = CardScannerPlatform.instance;
    addTearDown(() => CardScannerPlatform.instance = original);
    final fake = FakeCardScannerPlatform();
    CardScannerPlatform.instance = fake;
    expect(CardScannerPlatform.instance, same(fake));
  });

  test('rejects an implementation that only implements it', () {
    expect(
      () => CardScannerPlatform.instance = _Implements(),
      throwsA(isA<AssertionError>()),
    );
  });

  test('unimplemented methods throw UnimplementedError', () {
    final partial = _Partial();
    expect(partial.checkPermission, throwsUnimplementedError);
    expect(partial.requestPermission, throwsUnimplementedError);
    expect(partial.openAppSettings, throwsUnimplementedError);
    expect(
      () => partial.start(const ScannerConfig()),
      throwsUnimplementedError,
    );
    expect(partial.stop, throwsUnimplementedError);
    expect(() => partial.setPaused(paused: true), throwsUnimplementedError);
    expect(() => partial.setTorch(enabled: true), throwsUnimplementedError);
    expect(() => partial.setRegionOfInterest(null), throwsUnimplementedError);
    expect(
      () => partial.recognizeImage(Uint8List(0)),
      throwsUnimplementedError,
    );
    expect(() => partial.events, throwsUnimplementedError);
  });
}
