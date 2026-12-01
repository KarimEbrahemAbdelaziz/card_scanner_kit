import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

const _box = NormalizedRect(left: 0, top: 0, width: 0.1, height: 0.1);

CardParseResult _frame({
  String? number,
  CardNumberLayout layout = CardNumberLayout.row,
  CardExpiry? expiry,
  String? name,
  double confidence = 0.8,
}) => CardParseResult(
  number: number == null
      ? null
      : NumberRead(
          CardNumber(number),
          confidence: confidence,
          boxes: const [_box],
          layout: layout,
        ),
  expiry: expiry == null ? null : FieldRead(expiry, confidence: confidence),
  holderName: name == null ? null : FieldRead(name, confidence: confidence),
);

Duration _ms(int value) => Duration(milliseconds: value);

void main() {
  group('FieldVoter', () {
    test('locks after enough agreeing reads', () {
      final voter = FieldVoter<String>(threshold: 3);
      expect(voter.add('A'), isFalse);
      expect(voter.add('B'), isFalse);
      expect(voter.add('A'), isFalse);
      expect(voter.leader, 'A');
      expect(voter.add('A'), isTrue);
      expect(voter.locked, 'A');
    });

    test('stays locked', () {
      final voter = FieldVoter<String>(threshold: 1)..add('A');
      for (var i = 0; i < 10; i++) {
        voter.add('B');
      }
      expect(voter.locked, 'A');
      expect(voter.leader, 'A');
    });

    test('forgets reads outside its window', () {
      final voter = FieldVoter<String>(threshold: 3, window: 4)
        ..add('A')
        ..add('A')
        ..add('B')
        ..add('B')
        ..add('B'); // The first A falls out of the window.
      expect(voter.locked, 'B');
      expect(voter.votesFor('A'), 1);
    });

    test('breaks ties in favour of the latest read', () {
      final voter = FieldVoter<String>(threshold: 3)
        ..add('A')
        ..add('B');
      expect(voter.leader, 'B');
    });

    test('resets', () {
      final voter = FieldVoter<String>(threshold: 1)..add('A');
      voter.reset();
      expect(voter.isLocked, isFalse);
      expect(voter.leader, isNull);
    });

    test('rejects invalid settings', () {
      expect(() => FieldVoter<String>(threshold: 0), throwsArgumentError);
      expect(
        () => FieldVoter<String>(threshold: 5, window: 3),
        throwsArgumentError,
      );
    });
  });

  group('CardScanAggregator', () {
    test('locks fields at their thresholds', () {
      final aggregator = CardScanAggregator();
      final expiry = CardExpiry(8, 2029);
      late ScanProgress progress;
      for (var i = 0; i < 3; i++) {
        progress = aggregator.add(
          _frame(number: '4242424242424242', expiry: expiry, name: 'JANE DOE'),
          at: _ms(i * 100),
        );
      }
      expect(progress.number.isLocked, isTrue);
      expect(progress.number.lockedAt, _ms(200));
      expect(progress.expiry.isLocked, isTrue);
      expect(progress.holderName.isLocked, isFalse, reason: 'needs 5');
      expect(progress.holderName.value, 'JANE DOE');
      expect(progress.holderName.fraction, closeTo(0.6, 1e-9));
      expect(progress.lockedFields, {CardField.number, CardField.expiry});
    });

    test('needs more frames for the number in lenient mode', () {
      final aggregator = CardScanAggregator(validation: CardValidation.lenient);
      for (var i = 0; i < 4; i++) {
        aggregator.add(_frame(number: '4000123456789010'), at: _ms(i));
      }
      expect(aggregator.progress.number.isLocked, isFalse);
      aggregator.add(_frame(number: '4000123456789010'), at: _ms(5));
      expect(aggregator.progress.number.isLocked, isTrue);
    });

    test('is not fooled by an occasional misread', () {
      final aggregator = CardScanAggregator();
      final reads = [
        '4242424242424242',
        '4242424242424267', // misread, still Luhn-valid
        '4242424242424242',
        '4242424242424242',
      ];
      for (var i = 0; i < reads.length; i++) {
        aggregator.add(_frame(number: reads[i]), at: _ms(i));
      }
      expect(aggregator.progress.number.value?.digits, '4242424242424242');
      expect(aggregator.progress.number.isLocked, isTrue);
    });

    test('reports the most common layout and average confidence', () {
      final aggregator = CardScanAggregator()
        ..add(
          _frame(number: '4242424242424242', layout: CardNumberLayout.column),
          at: _ms(0),
        )
        ..add(
          _frame(
            number: '4242424242424242',
            layout: CardNumberLayout.column,
            confidence: 0.6,
          ),
          at: _ms(1),
        )
        ..add(_frame(number: '4242424242424242'), at: _ms(2));
      final progress = aggregator.progress;
      expect(progress.layout, CardNumberLayout.column);
      expect(progress.number.confidence, closeTo((0.8 + 0.6 + 0.8) / 3, 1e-9));
    });

    test('builds a card from the locked fields only', () {
      final aggregator = CardScanAggregator();
      for (var i = 0; i < 3; i++) {
        aggregator.add(
          _frame(
            number: '4242424242424242',
            expiry: CardExpiry(8, 2029),
            name: 'JANE DOE',
          ),
          at: _ms(i),
        );
      }
      final card = aggregator.progress.toScannedCard();
      expect(card?.number.digits, '4242424242424242');
      expect(card?.expiry, CardExpiry(8, 2029));
      expect(card?.holderName, isNull, reason: 'the name is not locked yet');
    });

    test('resets', () {
      final aggregator = CardScanAggregator();
      for (var i = 0; i < 3; i++) {
        aggregator.add(_frame(number: '4242424242424242'), at: _ms(i));
      }
      aggregator.reset();
      expect(aggregator.progress.number.isDetected, isFalse);
      expect(aggregator.progress.toScannedCard(), isNull);
    });
  });

  group('RequiredFieldsPolicy', () {
    ScanProgress progress({
      Duration? number,
      Duration? expiry,
      Duration? holderName,
    }) => ScanProgress(
      number: FieldProgress(threshold: 3, lockedAt: number),
      expiry: FieldProgress(threshold: 3, lockedAt: expiry),
      holderName: FieldProgress(threshold: 5, lockedAt: holderName),
    );

    const policy = RequiredFieldsPolicy();

    test('waits for the number', () {
      expect(policy.isComplete(progress(expiry: _ms(0)), _ms(5000)), isFalse);
    });

    test('completes at once when every field is locked', () {
      final all = progress(
        number: _ms(100),
        expiry: _ms(100),
        holderName: _ms(100),
      );
      expect(policy.isComplete(all, _ms(100)), isTrue);
    });

    test('waits the grace period for optional fields', () {
      final numberOnly = progress(number: _ms(1000));
      expect(policy.isComplete(numberOnly, _ms(2000)), isFalse);
      expect(policy.isComplete(numberOnly, _ms(2500)), isTrue);
    });

    test('requires every required field', () {
      const strict = RequiredFieldsPolicy(
        required: {CardField.number, CardField.expiry},
        optional: {},
      );
      expect(strict.isComplete(progress(number: _ms(0)), _ms(9000)), isFalse);
      expect(
        strict.isComplete(progress(number: _ms(0), expiry: _ms(400)), _ms(400)),
        isTrue,
      );
    });

    test('always requires the number', () {
      const noNumber = RequiredFieldsPolicy(required: {CardField.expiry});
      expect(noNumber.isComplete(progress(expiry: _ms(0)), _ms(9000)), isFalse);
    });
  });
}
