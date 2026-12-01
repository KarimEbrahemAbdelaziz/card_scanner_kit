import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

void main() {
  group('Luhn', () {
    test('accepts valid numbers', () {
      for (final digits in [
        '4242424242424242',
        '5555555555554444',
        '378282246310005',
        '30569309025904',
        '6205500000000000004',
      ]) {
        expect(Luhn.isValid(digits), isTrue, reason: digits);
      }
    });

    test('rejects invalid, empty and non-digit input', () {
      expect(Luhn.isValid('4000123456789010'), isFalse);
      expect(Luhn.isValid(''), isFalse);
      expect(Luhn.isValid('4242 4242'), isFalse);
    });

    test('computes the check digit', () {
      expect(Luhn.checkDigit('424242424242424'), 2);
      expect(Luhn.checkDigit('446404000000000'), 7);
      expect(() => Luhn.checkDigit('12a'), throwsFormatException);
    });
  });

  group('IinRange', () {
    test('matches prefixes inside an inclusive range', () {
      const range = IinRange('2221', '2720');
      expect(range.matches('2221000000000000'), isTrue);
      expect(range.matches('2720990000000000'), isTrue);
      expect(range.matches('2220990000000000'), isFalse);
      expect(range.matches('2721000000000000'), isFalse);
      expect(range.matches('222'), isFalse);
    });
  });

  group('CardBrandRegistry.standard', () {
    const registry = CardBrandRegistry.standard;

    test('identifies each built-in network', () {
      final expected = {
        '4242424242424242': CardBrand.visa,
        '5555555555554444': CardBrand.mastercard,
        '2223003122003222': CardBrand.mastercard,
        '378282246310005': CardBrand.amex,
        '6011111111111117': CardBrand.discover,
        '3566002020360505': CardBrand.jcb,
        '30569309025904': CardBrand.dinersClub,
        '6200000000000005': CardBrand.unionPay,
        '6304000000000000': CardBrand.maestro,
        '4464040000000007': CardBrand.mada,
        '5888451234567890': CardBrand.mada,
        '9682080011223342': CardBrand.mada,
        '1234567890123452': CardBrand.unknown,
      };
      expected.forEach((digits, brand) {
        expect(registry.brandOf(digits), brand, reason: digits);
      });
    });

    test('lets Mada win over Visa and Mastercard on co-badged cards', () {
      expect(registry.brandOf('4406479876543214'), CardBrand.mada);
      expect(registry.brandOf('5222220000111125'), CardBrand.mastercard);
      expect(registry.brandOf('5297410000000000'), CardBrand.mada);
    });

    test('carries the published Mada BIN table', () {
      expect(madaBins, hasLength(97));
      expect(madaBins.every((range) => range.prefixLength == 6), isTrue);
      expect(madaBins.toSet(), hasLength(97), reason: 'no duplicates');
    });

    test('checks lengths per network', () {
      expect(registry.allowsLength('4242424242424242'), isTrue);
      expect(registry.allowsLength('424242424242424'), isFalse);
      expect(registry.allowsLength('378282246310005'), isTrue);
      expect(registry.allowsLength('3782822463100051'), isFalse);
      expect(registry.allowsLength('6205500000000000004'), isTrue);
      expect(registry.allowsLength('4464040000000007123'), isFalse);
      // Unknown networks may have 13 to 19 digits.
      expect(registry.allowsLength('1234567890123'), isTrue);
      expect(registry.allowsLength('123456789012'), isFalse);
    });
  });

  group('extending the registry', () {
    const custom = CardBrand('acme', 'Acme Pay');

    test('adds a network', () {
      final registry = CardBrandRegistry.standard.extend([
        const CardBrandRule(
          brand: custom,
          ranges: [IinRange('9999')],
          lengths: {16},
        ),
      ]);
      expect(registry.brandOf('9999000000000000'), custom);
      expect(registry.brandOf('4242424242424242'), CardBrand.visa);
    });

    test('adds a newly issued Mada BIN', () {
      final registry = CardBrandRegistry.standard.extend([
        const CardBrandRule(
          brand: CardBrand.mada,
          ranges: [IinRange('424242')],
          lengths: {16},
          priority: 10,
        ),
      ]);
      expect(registry.brandOf('4242424242424242'), CardBrand.mada);
    });

    test('removes a network', () {
      final registry = CardBrandRegistry.standard.without(CardBrand.mada);
      expect(registry.brandOf('4464040000000007'), CardBrand.visa);
    });
  });
}
