import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

import '../support/ocr.dart';

NumberRead? number(
  List<OcrLine> lines, {
  CardValidation validation = CardValidation.strict,
}) => parse(lines, validation: validation).number;

void main() {
  group('single row', () {
    test('reads a spaced row', () {
      final read = number([line('4242 4242 4242 4242', 0.08, 0.5, 0.8, 0.08)]);
      expect(read?.value.digits, '4242424242424242');
      expect(read?.layout, CardNumberLayout.row);
      expect(read?.boxes, hasLength(4));
      expect(read!.confidence, greaterThan(0.8));
    });

    test('joins groups the recognizer returned as separate lines', () {
      final read = number([
        line('4242', 0.08, 0.5, 0.17, 0.08),
        line('4242', 0.29, 0.505, 0.17, 0.08),
        line('4242', 0.50, 0.5, 0.17, 0.08),
        line('4242', 0.71, 0.495, 0.17, 0.08),
      ]);
      expect(read?.value.digits, '4242424242424242');
      expect(read?.layout, CardNumberLayout.row);
    });

    test('reads an unspaced run and a run with missing spaces', () {
      expect(
        number([line('4242424242424242', 0.08, 0.5, 0.8, 0.08)])?.value.digits,
        '4242424242424242',
      );
      expect(
        number([
          line('42424242 4242 4242', 0.08, 0.5, 0.8, 0.08),
        ])?.value.digits,
        '4242424242424242',
      );
    });

    test('reads American Express 4-6-5 and Diners Club 4-6-4', () {
      final amex = number([line('3782 822463 10005', 0.08, 0.5, 0.8, 0.08)]);
      expect(amex?.value.digits, '378282246310005');
      expect(amex?.value.brand, CardBrand.amex);
      final diners = number([line('3056 930902 5904', 0.08, 0.5, 0.8, 0.08)]);
      expect(diners?.value.brand, CardBrand.dinersClub);
    });

    test('reads a 19-digit number', () {
      final read = number([
        line('4000 0566 5566 5557 005', 0.05, 0.5, 0.9, 0.08),
      ]);
      expect(read?.value.digits, '4000056655665557005');
    });

    test('prefers a valid 16-digit reading over a 19-digit one', () {
      final read = number([
        line('4242 4242 4242 4242 006', 0.05, 0.5, 0.9, 0.08),
      ]);
      expect(read?.value.digits, '4242424242424242');
    });

    test('repairs misread digits', () {
      final read = number([line('4O00 O566 5S66 5556', 0.08, 0.5, 0.8, 0.08)]);
      expect(read?.value.digits, '4000056655665556');
    });

    test('drops box borders around each group', () {
      final read = number([
        line('|4242| |4242| [4242] (4242)', 0.05, 0.5, 0.9, 0.08),
      ]);
      expect(read?.value.digits, '4242424242424242');
    });

    test('ignores small printed codes nearby', () {
      final read = number([
        line('4242 4242 4242 4242', 0.08, 0.5, 0.8, 0.08),
        line('G&D 2101 3344 5566', 0.6, 0.9, 0.3, 0.025),
      ]);
      expect(read?.value.digits, '4242424242424242');
    });
  });

  group('single column', () {
    test('reads four stacked groups', () {
      final read = number(column(['4464', '0400', '0000', '0007']));
      expect(read?.value.digits, '4464040000000007');
      expect(read?.value.brand, CardBrand.mada);
      expect(read?.layout, CardNumberLayout.column);
      expect(read?.boxes, hasLength(4));
    });

    test('reads boxed groups whose borders were recognized', () {
      final read = number(column(['|4464|', '[0400]', 'I0000', '(0007)']));
      expect(read?.value.digits, '4464040000000007');
      expect(read?.layout, CardNumberLayout.column);
    });

    test('reads boxed groups whose borders were read as 1', () {
      final read = number(column(['14464', '04001', '10000', '00071']));
      expect(read?.value.digits, '4464040000000007');
    });

    test('keeps a name beside the column out of the number', () {
      final read = number([
        ...column(['4464', '0400', '0000', '0007']),
        line('JANE A DOE', 0.36, 0.36, 0.4, 0.05),
        line('1234', 0.36, 0.5, 0.12, 0.05),
      ]);
      expect(read?.value.digits, '4464040000000007');
    });

    test('tolerates small misalignment between rows', () {
      final lines = column(['4464', '0400', '0000', '0007']);
      final jittered = [
        for (var i = 0; i < lines.length; i++)
          line(
            lines[i].text,
            lines[i].box.left + (i.isEven ? 0.012 : -0.01),
            lines[i].box.top,
            lines[i].box.width * (i.isEven ? 1.05 : 0.97),
            lines[i].box.height,
          ),
      ];
      expect(number(jittered)?.layout, CardNumberLayout.column);
    });

    test('does not join groups that are too far apart', () {
      expect(
        number(column(['4464', '0400', '0000', '0007'], gap: 0.2)),
        isNull,
      );
    });
  });

  group('2×2 grid', () {
    test('reads two rows of two groups', () {
      final read = number([
        line('4242 4242', 0.08, 0.45, 0.4, 0.08),
        line('4242 4242', 0.08, 0.57, 0.4, 0.08),
      ]);
      expect(read?.value.digits, '4242424242424242');
      expect(read?.layout, CardNumberLayout.grid);
    });
  });

  group('validation', () {
    final example = [line('4000 1234 5678 9010', 0.08, 0.5, 0.8, 0.08)];

    test('strict mode rejects a number that fails the Luhn check', () {
      expect(number(example), isNull);
    });

    test('lenient mode accepts it when the grouping is exact', () {
      final read = number(example, validation: CardValidation.lenient);
      expect(read?.value.digits, '4000123456789010');
      expect(read!.confidence, lessThan(0.7));
    });

    test('lenient mode still needs a grouping without a valid checksum', () {
      expect(
        number([
          line('4000123456789010', 0.08, 0.5, 0.8, 0.08),
        ], validation: CardValidation.lenient),
        isNull,
      );
    });

    test('rejects lengths the network does not issue', () {
      // Valid Luhn, but American Express numbers have 15 digits.
      expect(
        number([line('3782 8224 6310 0052', 0.08, 0.5, 0.8, 0.08)]),
        isNull,
      );
    });
  });

  group('distractors', () {
    test('ignores phone number lines', () {
      expect(
        number([line('TEL 4242 4242 4242 4242', 0.08, 0.5, 0.8, 0.05)]),
        isNull,
      );
      expect(
        number([line('+966 4242 4242 4242 4242', 0.08, 0.5, 0.8, 0.05)]),
        isNull,
      );
      final read = number([
        line('4242 4242 4242 4242', 0.08, 0.4, 0.8, 0.08),
        line('Customer service 800 124 0006', 0.08, 0.8, 0.6, 0.03),
      ]);
      expect(read?.value.digits, '4242424242424242');
    });

    test('ignores groups after a security code label', () {
      List<OcrLine> card(String lastLine) => [
        ...column(['4464', '0400', '0000']),
        line(lastLine, 0.0, 0.25 + 3 * 0.105, 0.28, 0.07),
      ];
      // Control: any other word keeps the fourth group in the column.
      expect(number(card('NUM 0007'))?.value.digits, '4464040000000007');
      expect(number(card('CVV 0007')), isNull);
    });

    test('ignores a short code beside a security code label', () {
      // The 16-digit prefix fails the Luhn check; only the 19-digit reading
      // with the trailing group passes.
      final row = [
        line('4000 0566 5566 5557', 0.04, 0.4, 0.72, 0.08),
        line('005', 0.80, 0.4, 0.135, 0.08),
      ];
      expect(number(row)?.value.digits, '4000056655665557005');
      expect(number([...row, line('CVV', 0.80, 0.34, 0.08, 0.04)]), isNull);
    });
  });

  test('lists every acceptable candidate, best first', () {
    final candidates = const CardNumberExtractor().candidates(
      ParseContext(
        lines: [line('4242 4242 4242 4242 006', 0.05, 0.5, 0.9, 0.08)],
      ),
    );
    expect(candidates.map((read) => read.value.digits), [
      '4242424242424242',
      '4242424242424242006',
    ]);
  });
}
