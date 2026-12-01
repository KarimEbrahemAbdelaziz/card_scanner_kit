import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

import '../support/ocr.dart';

CardExpiry? expiry(List<OcrLine> lines) => parse(lines).expiry?.value;

void main() {
  test('reads a date after a label on the same line', () {
    expect(
      expiry([line('VALID THRU 08/29', 0.3, 0.65, 0.3, 0.04)]),
      CardExpiry(8, 2029),
    );
    expect(
      expiry([line('GOOD THRU 08/2029', 0.3, 0.65, 0.3, 0.04)]),
      CardExpiry(8, 2029),
    );
    expect(
      expiry([line('EXPIRES 08-29', 0.3, 0.65, 0.3, 0.04)]),
      CardExpiry(8, 2029),
    );
  });

  test('reads a date to the right of a label', () {
    expect(
      expiry([
        line('VALID THRU', 0.3, 0.66, 0.12, 0.03),
        line('08/29', 0.44, 0.65, 0.12, 0.05),
      ]),
      CardExpiry(8, 2029),
    );
  });

  test('reads a date below a label', () {
    expect(
      expiry([
        line('MONTH/YEAR', 0.3, 0.62, 0.12, 0.025),
        line('08/29', 0.3, 0.655, 0.12, 0.05),
      ]),
      CardExpiry(8, 2029),
    );
  });

  test('reads a date beside a label wrapped over two lines', () {
    expect(
      expiry([
        line('EXP.', 0.36, 0.55, 0.06, 0.03),
        line('DATE', 0.36, 0.585, 0.06, 0.03),
        line('08/29', 0.44, 0.555, 0.12, 0.05),
      ]),
      CardExpiry(8, 2029),
    );
    expect(
      expiry([
        line('VALID', 0.36, 0.55, 0.07, 0.03),
        line('THRU', 0.36, 0.585, 0.07, 0.03),
        line('08/29', 0.45, 0.555, 0.12, 0.05),
      ]),
      CardExpiry(8, 2029),
    );
  });

  test('ignores dates after VALID FROM and MEMBER SINCE', () {
    expect(
      expiry([line('VALID FROM 01/25 VALID THRU 01/30', 0.1, 0.65, 0.7, 0.04)]),
      CardExpiry(1, 2030),
    );
    expect(
      expiry([
        line('MEMBER SINCE 05/26', 0.1, 0.6, 0.4, 0.04),
        line('VALID THRU 05/31', 0.1, 0.66, 0.4, 0.04),
      ]),
      CardExpiry(5, 2031),
    );
    expect(expiry([line('MEMBER SINCE 05/26', 0.1, 0.6, 0.4, 0.04)]), isNull);
  });

  test('takes the latest plausible date without a label', () {
    expect(
      expiry([line('01/25 - 01/30', 0.3, 0.65, 0.3, 0.04)]),
      CardExpiry(1, 2030),
    );
    expect(expiry([line('08/29', 0.3, 0.65, 0.12, 0.04)]), CardExpiry(8, 2029));
  });

  test('accepts a date without a separator only next to a label', () {
    expect(
      expiry([line('EXP 1029', 0.3, 0.65, 0.2, 0.04)]),
      CardExpiry(10, 2029),
    );
    expect(
      expiry([
        line('VALID THRU', 0.3, 0.66, 0.12, 0.03),
        line('1029', 0.44, 0.65, 0.1, 0.05),
      ]),
      CardExpiry(10, 2029),
    );
    expect(expiry([line('1029', 0.44, 0.65, 0.1, 0.05)]), isNull);
  });

  test('repairs misread digits', () {
    expect(
      expiry([line('VALID THRU O8/2S', 0.3, 0.65, 0.3, 0.04)]),
      CardExpiry(8, 2025),
    );
  });

  test('ignores implausible dates', () {
    expect(expiry([line('VALID THRU 13/29', 0.3, 0.65, 0.3, 0.04)]), isNull);
    expect(expiry([line('VALID THRU 08/99', 0.3, 0.65, 0.3, 0.04)]), isNull);
    expect(expiry([line('VALID THRU 08/24', 0.3, 0.65, 0.3, 0.04)]), isNull);
    // One year back is still plausible: the card may have just expired.
    expect(
      expiry([line('VALID THRU 08/25', 0.3, 0.65, 0.3, 0.04)]),
      CardExpiry(8, 2025),
    );
  });

  test('does not read the card number as a date', () {
    expect(
      expiry([
        line('EXP', 0.02, 0.5, 0.05, 0.03),
        line('1029 4242 4242 4247', 0.08, 0.49, 0.8, 0.08),
      ]),
      isNull,
      reason: '1029 is a group of the number (Luhn-valid), not a date',
    );
  });

  test('is more confident next to a label', () {
    final labelled = parse([line('VALID THRU 08/29', 0.3, 0.65, 0.3, 0.04)]);
    final bare = parse([line('08/29', 0.3, 0.65, 0.12, 0.04)]);
    expect(labelled.expiry!.confidence, greaterThan(bare.expiry!.confidence));
  });
}
