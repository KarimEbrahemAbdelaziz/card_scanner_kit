import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _box = NormalizedBox(left: 0.1, top: 0.5, width: 0.8, height: 0.08);
const _line = RecognizedTextLine('4242 4242 4242 4242', _box);

Matcher _throwsCode(ScannerErrorCode code) =>
    throwsA(isA<CardScannerException>().having((e) => e.code, 'code', code));

void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = FakeCardScannerPlatform());
  tearDown(() => fake.dispose());

  group('permission', () {
    test('a prompt changes a requestable status', () async {
      fake
        ..permission = ScannerPermissionStatus.notDetermined
        ..permissionAfterRequest = ScannerPermissionStatus.denied;
      expect(await fake.requestPermission(), ScannerPermissionStatus.denied);
      fake.permissionAfterRequest = ScannerPermissionStatus.granted;
      expect(await fake.requestPermission(), ScannerPermissionStatus.granted);
    });

    test('a prompt cannot change a permanent denial', () async {
      fake.permission = ScannerPermissionStatus.permanentlyDenied;
      expect(
        await fake.requestPermission(),
        ScannerPermissionStatus.permanentlyDenied,
      );
    });

    test('start needs permission', () async {
      fake.permission = ScannerPermissionStatus.denied;
      await expectLater(
        fake.start(const ScannerConfig()),
        _throwsCode(ScannerErrorCode.permissionDenied),
      );
      fake.permission = ScannerPermissionStatus.restricted;
      await expectLater(
        fake.start(const ScannerConfig()),
        _throwsCode(ScannerErrorCode.permissionRestricted),
      );
      expect(fake.isRunning, isFalse);
    });

    test('records settings requests', () async {
      expect(await fake.openAppSettings(), isTrue);
      expect(fake.settingsOpened, 1);
    });
  });

  group('session', () {
    test('runs, pauses, toggles the torch and stops', () async {
      const config = ScannerConfig(regionOfInterest: _box);
      final preview = await fake.start(config);
      expect(preview, fake.preview);
      expect(fake.config, config);
      expect(fake.isRunning, isTrue);
      expect(fake.regionOfInterest, _box);

      await fake.setPaused(paused: true);
      expect(fake.isPaused, isTrue);
      await fake.setTorch(enabled: true);
      expect(fake.isTorchOn, isTrue);
      await fake.setRegionOfInterest(null);
      expect(fake.regionOfInterest, isNull);

      await fake.stop();
      expect(fake.isRunning, isFalse);
      expect(fake.isTorchOn, isFalse);
      expect(fake.calls, [
        'start',
        'setPaused',
        'setTorch',
        'setRegionOfInterest',
        'stop',
      ]);
    });

    test('session calls need a running session', () async {
      await expectLater(
        fake.setPaused(paused: true),
        _throwsCode(ScannerErrorCode.notStarted),
      );
      await expectLater(
        fake.setTorch(enabled: true),
        _throwsCode(ScannerErrorCode.notStarted),
      );
      await expectLater(
        fake.setRegionOfInterest(null),
        _throwsCode(ScannerErrorCode.notStarted),
      );
    });

    test('a camera without a torch rejects turning it on', () async {
      fake.preview = const ScannerPreview(
        textureId: 1,
        width: 640,
        height: 480,
      );
      await fake.start(const ScannerConfig());
      await expectLater(
        fake.setTorch(enabled: true),
        _throwsCode(ScannerErrorCode.unsupported),
      );
      await fake.setTorch(enabled: false);
    });

    test('start can be made to fail', () async {
      fake.startError = const CardScannerException(
        ScannerErrorCode.cameraUnavailable,
      );
      await expectLater(
        fake.start(const ScannerConfig()),
        _throwsCode(ScannerErrorCode.cameraUnavailable),
      );
    });
  });

  group('frames', () {
    test('are delivered only while running and not paused', () async {
      final events = <ScannerEvent>[];
      fake.events.listen(events.add);

      expect(fake.emitLines([_line]), isFalse, reason: 'not started');
      await fake.start(const ScannerConfig());
      expect(fake.emitLines([_line]), isTrue);
      await fake.setPaused(paused: true);
      expect(fake.emitLines([_line]), isFalse, reason: 'paused');
      await fake.setPaused(paused: false);
      expect(fake.emitLines([_line]), isTrue);
      await pumpEventQueue();

      final frames = events.whereType<RecognizedTextEvent>().toList();
      expect(frames, hasLength(2));
      expect(frames.first.frame.lines.single, _line);
      expect(frames.first.frame.imageWidth, 1920);
      expect(frames.last.frame.timestamp, const Duration(milliseconds: 100));
    });

    test('replay paces frames with fake time', () {
      fakeAsync((async) {
        final received = <ScannerEvent>[];
        fake.events.listen(received.add);
        fake.start(const ScannerConfig());
        async.flushMicrotasks();

        int? delivered;
        fake
            .replay(List.filled(5, const RecognizedTextFrame(lines: [_line])))
            .then((count) => delivered = count);
        async.elapse(const Duration(milliseconds: 250));
        expect(received, hasLength(2));
        async.elapse(const Duration(milliseconds: 300));
        expect(received, hasLength(5));
        expect(delivered, 5);
      });
    });

    test(
      'reports interruptions and errors; an error stops the session',
      () async {
        final events = <ScannerEvent>[];
        fake.events.listen(events.add);
        await fake.start(const ScannerConfig());
        fake
          ..emitInterrupted()
          ..emitResumed()
          ..emitError(
            const CardScannerException(ScannerErrorCode.cameraUnavailable),
          );
        await pumpEventQueue();
        expect(events, [
          const ScannerInterruptedEvent(ScannerInterruptionReason.cameraInUse),
          const ScannerResumedEvent(),
          const ScannerErrorEvent(
            CardScannerException(ScannerErrorCode.cameraUnavailable),
          ),
        ]);
        expect(fake.isRunning, isFalse);
      },
    );
  });

  group('still images', () {
    test('returns the configured result or error', () async {
      const frame = RecognizedTextFrame(lines: [_line]);
      fake.imageResult = frame;
      final bytes = Uint8List.fromList([9, 9]);
      expect(await fake.recognizeImage(bytes), frame);
      expect(fake.lastImage, bytes);

      fake.imageError = const CardScannerException(
        ScannerErrorCode.invalidImage,
      );
      await expectLater(
        fake.recognizeImage(bytes),
        _throwsCode(ScannerErrorCode.invalidImage),
      );
    });
  });
}
