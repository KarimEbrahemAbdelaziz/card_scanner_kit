import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

RecognizedTextLine _line(
  String text,
  double left,
  double top,
  double width,
  double height,
) => RecognizedTextLine(
  text,
  NormalizedBox(left: left, top: top, width: width, height: height),
  confidence: 0.9,
);

final _front = [
  _line('4242 4242 4242 4242', 0.07, 0.52, 0.8, 0.085),
  _line('VALID THRU 08/29', 0.4, 0.66, 0.3, 0.03),
  _line('JANE DOE', 0.07, 0.8, 0.24, 0.055),
];

RecognizedTextFrame _frame(int index, [List<RecognizedTextLine>? lines]) =>
    RecognizedTextFrame(
      lines: lines ?? _front,
      imageWidth: 1080,
      imageHeight: 1920,
      timestamp: Duration(milliseconds: index * 100),
    );

void main() {
  ScanSession session() => ScanSession(clock: () => DateTime(2026, 12));

  test('converts platform lines to parser lines', () {
    final line = _line('4242', 0.1, 0.2, 0.3, 0.04).toOcrLine();
    expect(line.text, '4242');
    expect(line.box.left, 0.1);
    expect(line.box.height, 0.04);
    expect(line.confidence, 0.9);
    expect(
      const RecognizedTextLine('x', NormalizedBox.full).toOcrLine().confidence,
      1,
    );
  });

  test('reports each frame and completes once every field locks', () {
    final scan = session();
    ScanStep? step;
    for (var i = 0; i < 4; i++) {
      step = scan.add(_frame(i));
      expect(step.result.number?.value.last4, '4242');
      expect(step.isComplete, isFalse, reason: 'the name needs 5 frames');
    }
    step = scan.add(_frame(4));
    expect(step.isComplete, isTrue);
    expect(step.card?.number.digits, '4242424242424242');
    expect(step.card?.expiry, CardExpiry(8, 2029));
    expect(step.card?.holderName, 'JANE DOE');
    expect(step.lines, hasLength(3));
  });

  test('completes after the grace period without optional fields', () {
    final scan = session();
    final numberOnly = [_front.first];
    for (var i = 0; i < 3; i++) {
      expect(scan.add(_frame(i, numberOnly)).isComplete, isFalse);
    }
    // The number locked at 200 ms; the default grace period is 1.5 s.
    expect(scan.add(_frame(16, numberOnly)).isComplete, isFalse);
    final step = scan.add(_frame(17, numberOnly));
    expect(step.isComplete, isTrue);
    expect(step.card?.expiry, isNull);
  });

  test('uses the parser validation for voting', () {
    final scan = ScanSession(
      parser: const CardTextParser(validation: CardValidation.lenient),
      clock: () => DateTime(2026, 12),
    );
    final example = [_line('4000 1234 5678 9010', 0.07, 0.52, 0.8, 0.085)];
    for (var i = 0; i < 4; i++) {
      scan.add(_frame(i, example));
    }
    expect(scan.progress.number.isLocked, isFalse, reason: 'lenient needs 5');
    scan.add(_frame(4, example));
    expect(scan.progress.number.isLocked, isTrue);
  });

  test('resets', () {
    final scan = session();
    for (var i = 0; i < 3; i++) {
      scan.add(_frame(i));
    }
    scan.reset();
    expect(scan.progress.number.isDetected, isFalse);
  });
}
