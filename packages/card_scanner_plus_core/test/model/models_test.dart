import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

void main() {
  group('CardNumber', () {
    test('parses digits with spaces or dashes', () {
      final number = CardNumber('4242 4242-4242 4242');
      expect(number.digits, '4242424242424242');
      expect(number.brand, CardBrand.visa);
      expect(number.isLuhnValid, isTrue);
      expect(number.last4, '4242');
    });

    test('rejects other characters and lengths', () {
      expect(CardNumber.tryParse('4242 4242 4242 424a'), isNull);
      expect(CardNumber.tryParse('42424242424'), isNull);
      expect(CardNumber.tryParse('42424242424242424242'), isNull);
      expect(() => CardNumber('nope'), throwsFormatException);
    });

    test('formats in the printed grouping', () {
      expect(CardNumber('4242424242424242').formatted, '4242 4242 4242 4242');
      expect(CardNumber('378282246310005').formatted, '3782 822463 10005');
      expect(CardNumber('30569309025904').formatted, '3056 930902 5904');
      expect(
        CardNumber('6205500000000000004').formatted,
        '6205 5000 0000 0000 004',
      );
    });

    test('masks all but the last four digits', () {
      expect(CardNumber('4242424242424242').masked, '•••• •••• •••• 4242');
      expect(CardNumber('378282246310005').masked, '•••• •••••• •0005');
      expect(CardNumber('4242424242424242').toString(), '•••• •••• •••• 4242');
    });

    test('is equal by digits', () {
      expect(CardNumber('4242424242424242'), CardNumber('4242-4242-4242-4242'));
    });
  });

  group('CardExpiry', () {
    test('parses common formats', () {
      expect(CardExpiry.tryParse('08/29'), CardExpiry(8, 2029));
      expect(CardExpiry.tryParse('08/2029'), CardExpiry(8, 2029));
      expect(CardExpiry.tryParse('08-29'), CardExpiry(8, 2029));
      expect(CardExpiry.tryParse('0829'), CardExpiry(8, 2029));
      expect(CardExpiry.tryParse('13/29'), isNull);
      expect(CardExpiry.tryParse('00/29'), isNull);
      expect(CardExpiry.tryParse('8/29'), isNull);
    });

    test('formats as MM/YY', () {
      expect(CardExpiry(8, 29).formatted, '08/29');
      expect(CardExpiry(12, 2030).toString(), '12/30');
    });

    test('is valid through the end of its month', () {
      final expiry = CardExpiry(8, 2029);
      expect(expiry.isExpired(now: DateTime(2029, 8, 31, 23, 59)), isFalse);
      expect(expiry.isExpired(now: DateTime(2029, 9)), isTrue);
      expect(
        CardExpiry(12, 2029).isExpired(now: DateTime(2029, 12, 31)),
        isFalse,
      );
      expect(CardExpiry(12, 2029).isExpired(now: DateTime(2030)), isTrue);
    });

    test('orders by date', () {
      expect(
        CardExpiry(1, 2030).compareTo(CardExpiry(12, 2029)),
        greaterThan(0),
      );
      expect(() => CardExpiry(13, 2029), throwsArgumentError);
    });
  });

  group('ScannedCard', () {
    test('masks the number and name when printed', () {
      final card = ScannedCard(
        number: CardNumber('4242424242424242'),
        expiry: CardExpiry(8, 2029),
        holderName: 'JANE DOE',
        layout: CardNumberLayout.column,
        numberConfidence: 0.9,
      );
      expect(card.brand, CardBrand.visa);
      expect(
        card.toString(),
        'ScannedCard(visa •••• •••• •••• 4242, expiry: 08/29, '
        'name: J*** D**, column)',
      );
    });
  });

  group('OCR input', () {
    test('round-trips through JSON', () {
      const frame = OcrFrame(
        timestamp: Duration(milliseconds: 120),
        lines: [
          OcrLine(
            '4242 4242 4242 4242',
            NormalizedRect(left: 0.1, top: 0.5, width: 0.8, height: 0.08),
            confidence: 0.9,
          ),
        ],
      );
      final decoded = OcrFrame.fromJson(frame.toJson());
      expect(decoded.timestamp, frame.timestamp);
      expect(decoded.lines, frame.lines);
    });

    test('masks digits when printed', () {
      const line = OcrLine(
        'NO 4242',
        NormalizedRect(left: 0, top: 0, width: 1, height: 1),
      );
      expect(line.toString(), startsWith('OcrLine("NO ••••"'));
    });

    test('rejects malformed JSON', () {
      expect(() => NormalizedRect.fromJson([1, 2]), throwsFormatException);
      expect(() => OcrLine.fromJson({'text': 1}), throwsFormatException);
    });
  });

  group('NormalizedRect', () {
    const a = NormalizedRect(left: 0.1, top: 0.1, width: 0.2, height: 0.1);
    const b = NormalizedRect(left: 0.2, top: 0.15, width: 0.2, height: 0.1);

    test('measures overlap', () {
      expect(a.horizontalOverlap(b), closeTo(0.1, 1e-9));
      expect(a.verticalOverlap(b), closeTo(0.05, 1e-9));
      expect(a.intersectionArea(b), closeTo(0.005, 1e-9));
    });

    test('unions and slices', () {
      final union = NormalizedRect.union([a, b]);
      expect(union.left, 0.1);
      expect(union.right, closeTo(0.4, 1e-9));
      expect(union.bottom, closeTo(0.25, 1e-9));
      final slice = a.sliceHorizontally(0.5, 1);
      expect(slice.left, closeTo(0.2, 1e-9));
      expect(slice.width, closeTo(0.1, 1e-9));
      expect(() => NormalizedRect.union([]), throwsStateError);
    });
  });
}
