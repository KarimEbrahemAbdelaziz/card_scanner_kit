import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

import '../support/ocr.dart';

final class _FixedName implements FieldExtractor<FieldRead<String>> {
  const _FixedName();

  @override
  FieldRead<String> extract(ParseContext context) =>
      const FieldRead('FROM EXTRACTOR', confidence: 1);
}

void main() {
  final front = [
    line('4242 4242 4242 4242', 0.07, 0.52, 0.8, 0.085),
    line('VALID THRU 08/29', 0.4, 0.66, 0.3, 0.03),
    line('JANE DOE', 0.07, 0.8, 0.24, 0.055),
  ];

  test('builds a card from one frame', () {
    final card = parse(front).toScannedCard();
    expect(card?.number.digits, '4242424242424242');
    expect(card?.brand, CardBrand.visa);
    expect(card?.expiry, CardExpiry(8, 2029));
    expect(card?.holderName, 'JANE DOE');
    expect(card?.layout, CardNumberLayout.row);
    expect(card?.numberConfidence, greaterThan(0.8));
  });

  test('reports an empty result for a frame without card text', () {
    final result = parse([line('HELLO', 0.1, 0.1, 0.2, 0.05)]);
    expect(result.isEmpty, isTrue);
    expect(result.toScannedCard(), isNull);
  });

  test('accepts a replacement extractor', () {
    const parser = CardTextParser(holderNameExtractor: _FixedName());
    expect(
      parser.parse(front, now: referenceNow).holderName?.value,
      'FROM EXTRACTOR',
    );
  });

  test('uses a custom brand registry', () {
    final parser = CardTextParser(
      brands: CardBrandRegistry.standard.extend([
        const CardBrandRule(
          brand: CardBrand.mada,
          ranges: [IinRange('424242')],
          lengths: {16},
          priority: 10,
        ),
      ]),
    );
    expect(
      parser.parse(front, now: referenceNow).number?.value.brand,
      CardBrand.mada,
    );
  });

  test('never prints the full number', () {
    final result = parse(front);
    expect(result.toString(), isNot(contains('4242424242424242')));
    expect(result.toString(), isNot(contains('4242 4242 4242 4242')));
    expect(result.toScannedCard().toString(), isNot(contains('JANE')));
  });
}
