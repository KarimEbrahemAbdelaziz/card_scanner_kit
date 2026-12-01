import 'dart:convert';
import 'dart:io';

import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:test/test.dart';

import 'support/ocr.dart';

/// Replays every recorded OCR sample in `test/fixtures` through the parser,
/// the frame voting and the scan policy, and checks the locked fields.
///
/// See `test/fixtures/README.md` for the format.
void main() {
  final files =
      Directory('test/fixtures')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('fixtures are present', () => expect(files, isNotEmpty));

  for (final file in files) {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final name = file.uri.pathSegments.last;

    test('$name: ${json['description']}', () {
      final validation = CardValidation.values.byName(
        json['validation']! as String,
      );
      final frames = [
        for (final frame in json['frames']! as List<Object?>)
          OcrFrame.fromJson(frame! as Map<String, Object?>),
      ];
      final expected = json['expected']! as Map<String, Object?>;

      final parser = CardTextParser(validation: validation);
      final aggregator = CardScanAggregator(validation: validation);
      // Loop the recording, as a camera held still keeps seeing the card.
      const replayedFrames = 10;
      var at = Duration.zero;
      for (var i = 0; i < replayedFrames; i++) {
        at = Duration(milliseconds: i * 100);
        aggregator.add(
          parser.parse(frames[i % frames.length].lines, now: referenceNow),
          at: at,
        );
      }
      final progress = aggregator.progress;

      T? locked<T extends Object>(FieldProgress<T> field) =>
          field.isLocked ? field.value : null;

      expect(
        locked(progress.number)?.digits,
        expected['number'],
        reason: 'number',
      );
      expect(
        locked(progress.expiry)?.formatted,
        expected['expiry'],
        reason: 'expiry',
      );
      expect(
        locked(progress.holderName),
        expected['holderName'],
        reason: 'name',
      );

      if (expected['number'] != null) {
        final card = progress.toScannedCard()!;
        expect(card.brand.id, expected['brand'], reason: 'brand');
        expect(card.layout.name, expected['layout'], reason: 'layout');
        expect(
          const RequiredFieldsPolicy().isComplete(progress, at),
          isTrue,
          reason: 'the scan completes',
        );
      } else {
        expect(progress.toScannedCard(), isNull);
      }
    });
  }
}
