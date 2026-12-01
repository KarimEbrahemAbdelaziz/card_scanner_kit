import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

import '../support/ocr.dart';

String? name(List<OcrLine> lines) => parse(lines).holderName?.value;

final _rowNumber = line('4242 4242 4242 4242', 0.08, 0.5, 0.8, 0.08);

void main() {
  test('reads the name below a row number', () {
    expect(
      name([_rowNumber, line('JANE DOE', 0.08, 0.78, 0.3, 0.055)]),
      'JANE DOE',
    );
  });

  test('reads the name beside a column number', () {
    expect(
      name([
        ...column(['4464', '0400', '0000', '0007']),
        line('JANE A. DOE', 0.36, 0.36, 0.36, 0.05),
      ]),
      'JANE A. DOE',
    );
  });

  test('skips networks, tiers, banks and printed labels', () {
    expect(
      name([
        line('EXAMPLE BANK', 0.08, 0.08, 0.4, 0.06),
        line('PLATINUM DEBIT', 0.55, 0.1, 0.35, 0.04),
        _rowNumber,
        line('VALID THRU', 0.4, 0.62, 0.12, 0.03),
        line('JANE DOE', 0.08, 0.78, 0.3, 0.055),
        line('AUTHORISED SIGNATURE', 0.08, 0.9, 0.3, 0.02),
      ]),
      'JANE DOE',
    );
    expect(
      name([_rowNumber, line('MASTERCARD WORLD', 0.08, 0.78, 0.4, 0.05)]),
      isNull,
    );
  });

  test('prefers the line closest to the number', () {
    expect(
      name([
        line('JOHN SMITH', 0.08, 0.05, 0.3, 0.05),
        _rowNumber,
        line('JANE DOE', 0.08, 0.64, 0.3, 0.055),
      ]),
      'JANE DOE',
    );
  });

  test('keeps the name when the recognizer joins it with the expiry', () {
    expect(
      name([_rowNumber, line('JANE DOE 08/29', 0.08, 0.78, 0.5, 0.055)]),
      'JANE DOE',
    );
  });

  test('accepts Arabic names written in Latin script', () {
    expect(
      name([
        _rowNumber,
        line('MOHAMMED BIN ALI AL SAUD', 0.08, 0.78, 0.6, 0.05),
      ]),
      'MOHAMMED BIN ALI AL SAUD',
    );
    expect(
      name([_rowNumber, line("ABDULLAH O'NEIL-SMITH", 0.08, 0.78, 0.6, 0.05)]),
      "ABDULLAH O'NEIL-SMITH",
    );
  });

  test('normalizes case and spacing', () {
    expect(
      name([_rowNumber, line('Jane   Doe', 0.08, 0.78, 0.3, 0.055)]),
      'JANE DOE',
    );
  });

  test('rejects lines that cannot be a name', () {
    for (final text in [
      'JANE',
      'A B C',
      'ALEXANDRIA CATHERINE MONTGOMERY',
      'WWW.EXAMPLE.COM',
      'J4NE DOE',
    ]) {
      expect(
        name([_rowNumber, line(text, 0.08, 0.78, 0.5, 0.05)]),
        isNull,
        reason: text,
      );
    }
  });

  test('can use a custom stoplist', () {
    const parser = CardTextParser(
      holderNameExtractor: HolderNameExtractor(
        stopWords: {...defaultHolderNameStopWords, 'ACME'},
      ),
    );
    final result = parser.parse([
      _rowNumber,
      line('ACME REWARDS', 0.08, 0.7, 0.3, 0.05),
    ], now: referenceNow);
    expect(result.holderName, isNull);
  });
}
