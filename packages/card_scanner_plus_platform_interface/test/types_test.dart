import 'dart:convert';

import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const box = NormalizedBox(left: 0.1, top: 0.2, width: 0.3, height: 0.04);

  group('round trips through the wire format', () {
    test('NormalizedBox', () {
      expect(NormalizedBox.fromWire(box.toWire()), box);
      expect(
        NormalizedBox.fromWire([0, 0, 1, 1]),
        NormalizedBox.full,
        reason: 'integers are accepted',
      );
    });

    test('ScannerConfig', () {
      const config = ScannerConfig(
        resolution: CameraResolution.veryHigh,
        regionOfInterest: box,
        maxFramesPerSecond: 5,
        recognitionMode: RecognitionMode.fast,
        secureScreen: true,
      );
      expect(ScannerConfig.fromWire(config.toWire()), config);
      expect(
        ScannerConfig.fromWire(const ScannerConfig().toWire()),
        const ScannerConfig(),
      );
    });

    test('ScannerPreview', () {
      const preview = ScannerPreview(
        textureId: 3,
        width: 1280,
        height: 720,
        quarterTurns: 3,
        hasTorch: true,
      );
      expect(ScannerPreview.fromWire(preview.toWire()), preview);
    });

    test('RecognizedTextFrame', () {
      const frame = RecognizedTextFrame(
        lines: [
          RecognizedTextLine('VALID THRU 08/29', box, confidence: 0.7),
          RecognizedTextLine('JANE DOE', box),
        ],
        imageWidth: 1920,
        imageHeight: 1080,
        timestamp: Duration(milliseconds: 1200),
        recognitionTime: Duration(milliseconds: 33),
      );
      expect(RecognizedTextFrame.fromWire(frame.toWire()), frame);
    });

    test('every ScannerEvent', () {
      const events = <ScannerEvent>[
        RecognizedTextEvent(RecognizedTextFrame(lines: [])),
        ScannerInterruptedEvent(ScannerInterruptionReason.systemPressure),
        ScannerResumedEvent(),
        ScannerErrorEvent(
          CardScannerException(ScannerErrorCode.recognitionFailed, 'oops'),
        ),
      ];
      for (final event in events) {
        expect(ScannerEvent.fromWire(event.toWire()), event);
      }
    });
  });

  group('tolerant decoding', () {
    test('unknown enum names fall back to safe defaults', () {
      expect(CameraResolution.fromWire('8k'), CameraResolution.high);
      expect(RecognitionMode.fromWire(null), RecognitionMode.accurate);
      expect(
        ScannerInterruptionReason.fromWire('phoneCall'),
        ScannerInterruptionReason.unknown,
      );
      expect(ScannerErrorCode.fromWire('E_42'), ScannerErrorCode.unknown);
    });

    test('a frame without image size or timestamp still decodes', () {
      final frame = RecognizedTextFrame.fromWire({'lines': <Object?>[]});
      expect(frame.imageWidth, 0);
      expect(frame.timestamp, Duration.zero);
      expect(frame.recognitionTime, isNull);
    });

    test('quarter turns are normalized', () {
      final preview = ScannerPreview.fromWire({
        'textureId': 1,
        'width': 10,
        'height': 20,
        'quarterTurns': 5,
      });
      expect(preview.quarterTurns, 1);
    });

    test('decodes recorded core fixtures directly', () {
      // The shape of card_scanner_plus_core's OcrFrame JSON fixtures.
      final json = jsonDecode('''
        {
          "timestampMs": 100,
          "lines": [
            {"text": "4242 4242 4242 4242", "box": [0.07, 0.52, 0.8, 0.085], "confidence": 0.95}
          ]
        }
      ''');
      final frame = RecognizedTextFrame.fromWire(json);
      expect(frame.lines.single.text, '4242 4242 4242 4242');
      expect(frame.timestamp, const Duration(milliseconds: 100));
    });
  });

  group('malformed input', () {
    test('throws FormatException', () {
      expect(() => NormalizedBox.fromWire([1, 2, 3]), throwsFormatException);
      expect(() => NormalizedBox.fromWire('box'), throwsFormatException);
      expect(
        () => RecognizedTextLine.fromWire({'text': 4, 'box': box.toWire()}),
        throwsFormatException,
      );
      expect(
        () => ScannerPreview.fromWire({
          'textureId': 1.5,
          'width': 1,
          'height': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => RecognizedTextFrame.fromWire({'lines': 'x'}),
        throwsFormatException,
      );
    });
  });

  group('privacy', () {
    test('lines mask digits when printed', () {
      expect(
        const RecognizedTextLine('4242 4242', box).toString(),
        startsWith('RecognizedTextLine("•••• ••••"'),
      );
    });
  });

  group('ScannerPermissionStatus', () {
    test('knows when a prompt can still change it', () {
      expect(ScannerPermissionStatus.notDetermined.canRequest, isTrue);
      expect(ScannerPermissionStatus.denied.canRequest, isTrue);
      expect(ScannerPermissionStatus.permanentlyDenied.canRequest, isFalse);
      expect(ScannerPermissionStatus.restricted.canRequest, isFalse);
      expect(ScannerPermissionStatus.granted.canRequest, isFalse);
    });
  });

  test('ScannerConfig.copyWith replaces fields', () {
    final config = const ScannerConfig().copyWith(
      maxFramesPerSecond: 4,
      secureScreen: true,
    );
    expect(config.maxFramesPerSecond, 4);
    expect(config.secureScreen, isTrue);
    expect(config.resolution, CameraResolution.high);
  });
}
