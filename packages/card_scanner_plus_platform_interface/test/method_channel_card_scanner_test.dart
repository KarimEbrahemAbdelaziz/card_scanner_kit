import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The wire contract that the iOS and Android implementations follow.
/// PROTOCOL.md documents the same shapes; keep both in sync.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const methodChannel = MethodChannel(
    MethodChannelCardScanner.methodChannelName,
  );
  const eventChannel = EventChannel(MethodChannelCardScanner.eventChannelName);

  late MethodChannelCardScanner platform;
  late List<MethodCall> calls;
  late Object? Function(MethodCall call) respond;

  setUp(() {
    platform = MethodChannelCardScanner();
    calls = [];
    respond = (_) => null;
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      calls.add(call);
      return respond(call);
    });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(methodChannel, null)
      ..setMockStreamHandler(eventChannel, null);
  });

  test('uses the documented channel names', () {
    expect(methodChannel.name, 'dev.cardscannerplus/scanner');
    expect(eventChannel.name, 'dev.cardscannerplus/scanner/events');
  });

  group('permission', () {
    test('checkPermission sends no arguments and decodes the status', () async {
      respond = (_) => 'permanentlyDenied';
      expect(
        await platform.checkPermission(),
        ScannerPermissionStatus.permanentlyDenied,
      );
      expect(calls.single.method, 'checkPermission');
      expect(calls.single.arguments, isNull);
    });

    test('requestPermission decodes every status name', () async {
      for (final status in ScannerPermissionStatus.values) {
        respond = (_) => status.name;
        expect(await platform.requestPermission(), status);
      }
      expect(calls.map((c) => c.method).toSet(), {'requestPermission'});
    });

    test('reads an unknown status as denied', () async {
      respond = (_) => 'somethingNew';
      expect(await platform.checkPermission(), ScannerPermissionStatus.denied);
    });

    test('openAppSettings returns the platform result', () async {
      respond = (_) => true;
      expect(await platform.openAppSettings(), isTrue);
      respond = (_) => null;
      expect(await platform.openAppSettings(), isFalse);
    });
  });

  group('session', () {
    test('start sends the config map and decodes the preview', () async {
      respond = (_) => {
        'textureId': 7,
        'width': 1920, // whole numbers may arrive as int
        'height': 1080,
        'quarterTurns': 1,
        'hasTorch': true,
      };
      final preview = await platform.start(
        const ScannerConfig(
          regionOfInterest: NormalizedBox(
            left: 0.1,
            top: 0.2,
            width: 0.8,
            height: 0.5,
          ),
          maxFramesPerSecond: 8,
          recognitionMode: RecognitionMode.fast,
          secureScreen: true,
        ),
      );
      expect(calls.single.method, 'start');
      expect(calls.single.arguments, {
        'resolution': 'high',
        'regionOfInterest': [0.1, 0.2, 0.8, 0.5],
        'maxFramesPerSecond': 8,
        'recognitionMode': 'fast',
        'secureScreen': true,
      });
      expect(
        preview,
        const ScannerPreview(
          textureId: 7,
          width: 1920,
          height: 1080,
          quarterTurns: 1,
          hasTorch: true,
        ),
      );
      expect(preview.displayAspectRatio, closeTo(1080 / 1920, 1e-9));
    });

    test('start sends null for the whole image', () async {
      respond = (_) => {'textureId': 1, 'width': 1280.0, 'height': 720.0};
      final preview = await platform.start(const ScannerConfig());
      expect(
        (calls.single.arguments as Map<Object?, Object?>)['regionOfInterest'],
        isNull,
      );
      expect(preview.quarterTurns, 0);
      expect(preview.hasTorch, isFalse);
    });

    test('a malformed preview becomes a CardScannerException', () async {
      respond = (_) => {'width': 1};
      await expectLater(
        platform.start(const ScannerConfig()),
        throwsA(
          isA<CardScannerException>().having(
            (e) => e.code,
            'code',
            ScannerErrorCode.unknown,
          ),
        ),
      );
    });

    test('control calls send the documented arguments', () async {
      await platform.setPaused(paused: true);
      await platform.setTorch(enabled: true);
      await platform.setRegionOfInterest(
        const NormalizedBox(left: 0, top: 0.25, width: 1, height: 0.5),
      );
      await platform.setRegionOfInterest(null);
      await platform.stop();
      expect(calls.map((call) => [call.method, call.arguments]), [
        [
          'setPaused',
          {'paused': true},
        ],
        [
          'setTorch',
          {'enabled': true},
        ],
        [
          'setRegionOfInterest',
          {
            'region': [0.0, 0.25, 1.0, 0.5],
          },
        ],
        [
          'setRegionOfInterest',
          {'region': null},
        ],
        ['stop', null],
      ]);
    });
  });

  group('still images', () {
    test('recognizeImage sends the bytes and decodes the frame', () async {
      respond = (_) => {
        'lines': [
          {
            'text': '4242 4242 4242 4242',
            'box': [0.1, 0.5, 0.8, 0.08],
            'confidence': 0.9,
          },
          {
            'text': 'JANE DOE',
            'box': [0.1, 0.7, 0.3, 0.05],
          },
        ],
        'imageWidth': 1200,
        'imageHeight': 760,
        'recognitionMs': 85,
      };
      final bytes = Uint8List.fromList([1, 2, 3]);
      final frame = await platform.recognizeImage(bytes);
      expect(calls.single.method, 'recognizeImage');
      expect(calls.single.arguments, {'bytes': bytes});
      expect(frame.lines, hasLength(2));
      expect(frame.lines.first.confidence, 0.9);
      expect(frame.lines.last.confidence, isNull);
      expect(frame.imageWidth, 1200);
      expect(frame.recognitionTime, const Duration(milliseconds: 85));
    });
  });

  group('errors', () {
    test('platform error codes map to ScannerErrorCode', () async {
      for (final code in ScannerErrorCode.values) {
        respond = (_) => throw PlatformException(
          code: code.name,
          message: 'details for ${code.name}',
        );
        await expectLater(
          platform.start(const ScannerConfig()),
          throwsA(
            isA<CardScannerException>()
                .having((e) => e.code, 'code', code)
                .having(
                  (e) => e.message,
                  'message',
                  'details for ${code.name}',
                ),
          ),
        );
      }
    });

    test('an unknown error code maps to unknown', () async {
      respond = (_) => throw PlatformException(code: 'E_SOMETHING');
      await expectLater(
        platform.setTorch(enabled: true),
        throwsA(
          isA<CardScannerException>().having(
            (e) => e.code,
            'code',
            ScannerErrorCode.unknown,
          ),
        ),
      );
    });

    test('a missing implementation maps to unsupported', () async {
      messenger.setMockMethodCallHandler(methodChannel, null);
      await expectLater(
        platform.checkPermission(),
        throwsA(
          isA<CardScannerException>().having(
            (e) => e.code,
            'code',
            ScannerErrorCode.unsupported,
          ),
        ),
      );
    });
  });

  group('events', () {
    void mockEvents(
      void Function(MockStreamHandlerEventSink sink) emit, {
      void Function()? onCancel,
    }) {
      messenger.setMockStreamHandler(
        eventChannel,
        MockStreamHandler.inline(
          onListen: (arguments, sink) => emit(sink),
          onCancel: (arguments) => onCancel?.call(),
        ),
      );
    }

    test('decodes every event type', () async {
      mockEvents((sink) {
        sink
          ..success({
            'type': 'frame',
            'frame': {
              'lines': [
                {
                  'text': '4242',
                  'box': [0.1, 0.2, 0.2, 0.07],
                  'confidence': 0.8,
                },
              ],
              'imageWidth': 1920,
              'imageHeight': 1080,
              'timestampMs': 300,
              'recognitionMs': 40,
            },
          })
          ..success({'type': 'interrupted', 'reason': 'background'})
          ..success({'type': 'resumed'})
          ..success({
            'type': 'error',
            'code': 'cameraUnavailable',
            'message': 'gone',
          });
      });
      final events = await platform.events.take(4).toList();
      expect(events, [
        const RecognizedTextEvent(
          RecognizedTextFrame(
            lines: [
              RecognizedTextLine(
                '4242',
                NormalizedBox(left: 0.1, top: 0.2, width: 0.2, height: 0.07),
                confidence: 0.8,
              ),
            ],
            imageWidth: 1920,
            imageHeight: 1080,
            timestamp: Duration(milliseconds: 300),
            recognitionTime: Duration(milliseconds: 40),
          ),
        ),
        const ScannerInterruptedEvent(ScannerInterruptionReason.background),
        const ScannerResumedEvent(),
        const ScannerErrorEvent(
          CardScannerException(ScannerErrorCode.cameraUnavailable, 'gone'),
        ),
      ]);
    });

    test('turns stream errors into error events', () async {
      mockEvents(
        (sink) => sink.error(code: 'cameraUnavailable', message: 'unplugged'),
      );
      final event = await platform.events.first;
      expect(
        event,
        const ScannerErrorEvent(
          CardScannerException(ScannerErrorCode.cameraUnavailable, 'unplugged'),
        ),
      );
    });

    test('skips unknown event types and reports malformed ones', () async {
      mockEvents((sink) {
        sink
          ..success({'type': 'zoomChanged', 'zoom': 2})
          ..success({'type': 'frame', 'frame': 'not a map'})
          ..success({'type': 'resumed'});
      });
      final events = await platform.events.take(2).toList();
      expect(
        events.first,
        isA<ScannerErrorEvent>().having(
          (e) => e.error.code,
          'code',
          ScannerErrorCode.unknown,
        ),
      );
      expect(events.last, const ScannerResumedEvent());
    });

    test('cancels the native stream when the last listener leaves', () async {
      var cancelled = false;
      mockEvents(
        (sink) => sink.success({'type': 'resumed'}),
        onCancel: () => cancelled = true,
      );
      expect(platform.events.isBroadcast, isTrue);
      final first = platform.events.listen((_) {});
      final second = platform.events.listen((_) {});
      await pumpEventQueue();
      await first.cancel();
      await pumpEventQueue();
      expect(cancelled, isFalse, reason: 'one listener remains');
      await second.cancel();
      await pumpEventQueue();
      expect(cancelled, isTrue);
    });
  });
}
