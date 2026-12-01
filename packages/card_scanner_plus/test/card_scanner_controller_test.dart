import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  CardScannerController controller({
    CardScanOptions options = CardScanOptions.standard,
    DateTime? now,
  }) {
    final controller = CardScannerController(
      options: options,
      clock: () => now ?? DateTime(2026, 12),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  /// Emits [count] frames of [lines], letting each one arrive.
  Future<void> emit(int count, [List<RecognizedTextLine>? lines]) async {
    for (var i = 0; i < count; i++) {
      fake.emitLines(lines ?? cardFront);
      await settle();
    }
  }

  group('start', () {
    test('goes through permission and starting to scanning', () async {
      final scanner = controller();
      final states = <Type>[];
      scanner.addListener(() => states.add(scanner.value.runtimeType));

      await scanner.start();

      expect(states, [
        CardScanRequestingPermission,
        CardScanStarting,
        CardScanScanning,
      ]);
      final state = scanner.value as CardScanScanning;
      expect(state.preview, portraitPreview);
      expect(state.progress.number.isDetected, isFalse);
      expect(state.lastStep, isNull);
      expect(scanner.isCameraRunning, isTrue);
      expect(scanner.hasTorch, isTrue);
      expect(fake.isRunning, isTrue);
      expect(fake.hasListeners, isTrue);
      expect(fake.calls, isNot(contains('requestPermission')));
    });

    test('passes the camera options to the platform', () async {
      await controller(
        options: const CardScanOptions(
          resolution: CameraResolution.veryHigh,
          recognitionMode: RecognitionMode.fast,
          maxFramesPerSecond: 6,
          secureScreen: true,
        ),
      ).start();
      final config = fake.config!;
      expect(config.resolution, CameraResolution.veryHigh);
      expect(config.recognitionMode, RecognitionMode.fast);
      expect(config.maxFramesPerSecond, 6);
      expect(config.secureScreen, isTrue);
      expect(config.regionOfInterest, isNull);
    });

    test('asks for permission when it has not been decided', () async {
      fake.permission = ScannerPermissionStatus.notDetermined;
      final scanner = controller();
      await scanner.start();
      expect(fake.calls, contains('requestPermission'));
      expect(scanner.value, isA<CardScanScanning>());
    });

    test('fails when the user declines the prompt', () async {
      fake
        ..permission = ScannerPermissionStatus.notDetermined
        ..permissionAfterRequest = ScannerPermissionStatus.denied;
      final scanner = controller();
      await scanner.start();
      final error = (scanner.value as CardScanFailed).error;
      expect(error, isA<CardScanPermissionDenied>());
      expect((error as CardScanPermissionDenied).permanently, isFalse);
      expect(scanner.value.preview, isNull);
      expect(fake.calls, isNot(contains('start')));
    });

    test('fails without prompting when only Settings can help', () async {
      fake.permission = ScannerPermissionStatus.permanentlyDenied;
      final scanner = controller();
      await scanner.start();
      expect(
        scanner.value,
        isA<CardScanFailed>().having(
          (state) => state.error,
          'error',
          isA<CardScanPermissionDenied>().having(
            (error) => error.permanently,
            'permanently',
            isTrue,
          ),
        ),
      );
      expect(fake.calls, isNot(contains('requestPermission')));
    });

    test('fails when a device policy blocks the camera', () async {
      fake.permission = ScannerPermissionStatus.restricted;
      final scanner = controller();
      await scanner.start();
      expect(
        (scanner.value as CardScanFailed).error,
        isA<CardScanPermissionRestricted>(),
      );
    });

    test('fails when the camera cannot start', () async {
      fake.startError = const CardScannerException(
        ScannerErrorCode.cameraUnavailable,
        'In use',
      );
      final scanner = controller();
      await scanner.start();
      final error = (scanner.value as CardScanFailed).error;
      expect(error, isA<CardScanCameraUnavailable>());
      expect(error.message, 'In use');
      expect(scanner.isCameraRunning, isFalse);
    });

    test('restarts with fresh votes', () async {
      final scanner = controller();
      await scanner.start();
      await emit(2);
      expect(scanner.value.progress!.number.isDetected, isTrue);
      await scanner.start();
      expect(scanner.value.progress!.number.isDetected, isFalse);
      expect(fake.calls.where((call) => call == 'start'), hasLength(2));
    });

    test('throws after dispose', () async {
      final scanner = CardScannerController()..dispose();
      expect(scanner.start, throwsStateError);
    });
  });

  group('scanning', () {
    test('reports progress and completes once every field locks', () async {
      final scanner = controller();
      await scanner.start();

      await emit(1);
      final scanning = scanner.value as CardScanScanning;
      expect(scanning.progress.number.value?.last4, '4242');
      expect(scanning.lastStep?.lines, hasLength(3));

      await emit(4);
      final completed = scanner.value as CardScanCompleted;
      expect(completed.card.number.digits, '4242424242424242');
      expect(completed.card.expiry, CardExpiry(8, 2029));
      expect(completed.card.holderName, 'JANE DOE');
      expect(
        completed.preview,
        portraitPreview,
        reason: 'camera keeps running',
      );
      expect(fake.isPaused, isTrue, reason: 'recognition pauses');
      expect(fake.isRunning, isTrue);
    });

    test('ignores frames once complete', () async {
      final scanner = controller();
      await scanner.start();
      await emit(5);
      final completed = scanner.value;
      fake.emitFrame(RecognizedTextFrame(lines: cardFront));
      await settle();
      expect(scanner.value, same(completed));
    });

    test('waits for every required field', () async {
      final scanner = controller(
        options: const CardScanOptions(
          requiredFields: {CardField.number, CardField.expiry},
        ),
      );
      await scanner.start();
      for (var i = 0; i < 30; i++) {
        fake.emitLines(numberOnly, interval: const Duration(seconds: 1));
        await settle();
      }
      expect(scanner.value, isA<CardScanScanning>());
      expect(scanner.value.progress!.number.isLocked, isTrue);
    });

    test('uses a custom policy', () async {
      final scanner = controller(
        options: const CardScanOptions(policy: _NumberOnlyPolicy()),
      );
      await scanner.start();
      await emit(3);
      final card = (scanner.value as CardScanCompleted).card;
      expect(card.holderName, isNull, reason: 'did not wait for the name');
    });

    test('rejects an expired card unless allowed', () async {
      final scanner = controller(
        options: const CardScanOptions(acceptExpired: false),
        now: DateTime(2030),
      );
      await scanner.start();
      await emit(5);
      final failed = scanner.value as CardScanFailed;
      expect(failed.error, isA<CardScanCardExpired>());
      expect((failed.error as CardScanCardExpired).card.number.last4, '4242');
      expect(failed.preview, isNotNull, reason: 'camera keeps running');
      expect(fake.isPaused, isTrue);

      await scanner.reset();
      expect(scanner.value, isA<CardScanScanning>());
      expect(fake.isPaused, isFalse);
    });

    test('accepts an expired card by default', () async {
      final scanner = controller(now: DateTime(2030));
      await scanner.start();
      await emit(5);
      expect(scanner.value, isA<CardScanCompleted>());
    });

    test('flags interruptions until frames resume', () async {
      final scanner = controller();
      await scanner.start();
      await emit(1);
      fake.emitInterrupted();
      await settle();
      var state = scanner.value as CardScanScanning;
      expect(state.interrupted, isTrue);
      expect(state.progress.number.isDetected, isTrue, reason: 'votes kept');
      fake.emitResumed();
      await settle();
      state = scanner.value as CardScanScanning;
      expect(state.interrupted, isFalse);
    });

    test('fails and releases the camera on a session error', () async {
      final scanner = controller();
      await scanner.start();
      fake.emitError(
        const CardScannerException(ScannerErrorCode.cameraUnavailable),
      );
      await settle();
      final failed = scanner.value as CardScanFailed;
      expect(failed.error, isA<CardScanCameraUnavailable>());
      expect(failed.preview, isNull);
      expect(scanner.isCameraRunning, isFalse);
      expect(fake.calls.last, isNot('stop'), reason: 'the platform stopped');
    });
  });

  group('pause, resume and reset', () {
    test('pauses and resumes recognition', () async {
      final scanner = controller();
      await scanner.start();
      await emit(1);

      await scanner.pause();
      expect(scanner.value, isA<CardScanPaused>());
      expect(scanner.value.progress!.number.isDetected, isTrue);
      expect(fake.isPaused, isTrue);
      expect(fake.emitLines(cardFront), isFalse);

      await scanner.resume();
      expect(scanner.value, isA<CardScanScanning>());
      expect(fake.isPaused, isFalse);
      await emit(4);
      expect(scanner.value, isA<CardScanCompleted>());
    });

    test('ignores pause and resume in other states', () async {
      final scanner = controller();
      await scanner.pause();
      await scanner.resume();
      expect(scanner.value, isA<CardScanIdle>());
      expect(fake.calls, isEmpty);
    });

    test('resets the votes while scanning', () async {
      final scanner = controller();
      await scanner.start();
      await emit(2);
      await scanner.reset();
      expect(scanner.value, isA<CardScanScanning>());
      expect(scanner.value.progress!.number.isDetected, isFalse);
    });

    test('resets while paused without resuming', () async {
      final scanner = controller();
      await scanner.start();
      await emit(2);
      await scanner.pause();
      await scanner.reset();
      expect(scanner.value, isA<CardScanPaused>());
      expect(scanner.value.progress!.number.isDetected, isFalse);
      expect(fake.isPaused, isTrue);
    });

    test('scans another card after completing', () async {
      final scanner = controller();
      await scanner.start();
      await emit(5);
      await scanner.reset();
      expect(scanner.value, isA<CardScanScanning>());
      expect(fake.isPaused, isFalse);
      await emit(5);
      expect(scanner.value, isA<CardScanCompleted>());
    });
  });

  group('timeout', () {
    test('fails after the timeout, keeping the camera', () {
      fakeAsync((async) {
        final scanner = controller(
          options: const CardScanOptions(timeout: Duration(seconds: 5)),
        );
        scanner.start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(milliseconds: 4900));
        expect(scanner.value, isA<CardScanScanning>());
        async.elapse(const Duration(milliseconds: 100));
        final failed = scanner.value as CardScanFailed;
        expect(failed.error, isA<CardScanTimeout>());
        expect((failed.error as CardScanTimeout).after.inSeconds, 5);
        expect(failed.preview, isNotNull);
        expect(fake.isPaused, isTrue);

        scanner.reset();
        async.flushMicrotasks();
        expect(scanner.value, isA<CardScanScanning>());
      });
    });

    test('restarts the countdown after a pause', () {
      fakeAsync((async) {
        final scanner = controller(
          options: const CardScanOptions(timeout: Duration(seconds: 5)),
        );
        scanner.start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 4));
        scanner.pause();
        async.elapse(const Duration(seconds: 30));
        expect(scanner.value, isA<CardScanPaused>());
        scanner.resume();
        async.elapse(const Duration(seconds: 4));
        expect(scanner.value, isA<CardScanScanning>());
        async.elapse(const Duration(seconds: 1));
        expect(scanner.value, isA<CardScanFailed>());
      });
    });

    test('stops counting while the camera is interrupted', () {
      fakeAsync((async) {
        final scanner = controller(
          options: const CardScanOptions(timeout: Duration(seconds: 5)),
        );
        scanner.start();
        async.flushMicrotasks();
        fake.emitInterrupted();
        async.elapse(const Duration(seconds: 30));
        expect(scanner.value, isA<CardScanScanning>());
        fake.emitResumed();
        async.elapse(const Duration(seconds: 5));
        expect(scanner.value, isA<CardScanFailed>());
      });
    });

    test('does not fire after completion', () {
      fakeAsync((async) {
        final scanner = controller(
          options: const CardScanOptions(timeout: Duration(seconds: 1)),
        );
        scanner.start();
        async.flushMicrotasks();
        for (var i = 0; i < 5; i++) {
          fake.emitLines(cardFront);
          async.flushMicrotasks();
        }
        async.elapse(const Duration(seconds: 5));
        expect(scanner.value, isA<CardScanCompleted>());
      });
    });
  });

  group('torch', () {
    test('turns on and off', () async {
      final scanner = controller();
      var notified = 0;
      scanner.addListener(() => notified++);
      await scanner.start();
      notified = 0;

      await scanner.setTorch(true);
      expect(scanner.isTorchOn, isTrue);
      expect(fake.isTorchOn, isTrue);
      expect(notified, 1);

      await scanner.toggleTorch();
      expect(scanner.isTorchOn, isFalse);
      expect(fake.isTorchOn, isFalse);
    });

    test('does nothing while the camera is off', () async {
      final scanner = controller();
      await scanner.setTorch(true);
      expect(scanner.isTorchOn, isFalse);
      expect(fake.calls, isEmpty);
    });

    test('reports a camera without a torch', () async {
      fake.preview = const ScannerPreview(
        textureId: 1,
        width: 1080,
        height: 1920,
      );
      final scanner = controller();
      await scanner.start();
      expect(scanner.hasTorch, isFalse);
      await expectLater(
        scanner.setTorch(true),
        throwsA(isA<CardScanUnsupported>()),
      );
      expect(scanner.isTorchOn, isFalse);
    });
  });

  group('region of interest', () {
    const region = NormalizedBox(left: 0.1, top: 0.2, width: 0.8, height: 0.3);

    test('starts with a known guide region', () async {
      final scanner = controller()..setGuideRegion(region);
      await scanner.start();
      expect(fake.config!.regionOfInterest, region);
      expect(fake.calls, isNot(contains('setRegionOfInterest')));
    });

    test('sends the guide region once the camera runs', () async {
      final scanner = controller();
      await scanner.start();
      scanner
        ..setGuideRegion(region)
        ..setGuideRegion(region);
      await settle();
      expect(fake.regionOfInterest, region);
      expect(
        fake.calls.where((call) => call == 'setRegionOfInterest'),
        hasLength(1),
      );
    });

    test('reads the whole image unless restricted to the guide', () async {
      final scanner = controller()..setGuideRegion(region);
      await scanner.start();
      scanner.options = const CardScanOptions(restrictToGuide: false);
      await settle();
      expect(fake.regionOfInterest, isNull);
      scanner.options = CardScanOptions.standard;
      await settle();
      expect(fake.regionOfInterest, region);
    });
  });

  group('options', () {
    test('changing validation forgets the votes', () async {
      final scanner = controller();
      await scanner.start();
      await emit(2);
      scanner.options = const CardScanOptions(
        validation: CardValidation.lenient,
      );
      expect(scanner.options.validation, CardValidation.lenient);
      expect(scanner.value.progress!.number.isDetected, isFalse);
      await emit(4);
      expect(
        scanner.value.progress!.number.isLocked,
        isFalse,
        reason: 'lenient needs 5 agreeing frames',
      );
    });

    test('changing the orientation keeps the votes and notifies', () async {
      final scanner = controller();
      await scanner.start();
      await emit(2);
      var notified = 0;
      scanner
        ..addListener(() => notified++)
        ..options = scanner.options.copyWith(
          cardOrientation: CardOrientation.portrait,
        );
      expect(notified, 1);
      expect(scanner.value.progress!.number.isDetected, isTrue);
    });

    test('setting equal options does nothing', () {
      final scanner = controller();
      var notified = 0;
      scanner
        ..addListener(() => notified++)
        ..options = CardScanOptions.standard;
      expect(notified, 0);
    });
  });

  group('stop and dispose', () {
    test('stop releases the camera and returns to idle', () async {
      final scanner = controller();
      await scanner.start();
      await scanner.setTorch(true);
      await scanner.stop();
      expect(scanner.value, isA<CardScanIdle>());
      expect(scanner.isCameraRunning, isFalse);
      expect(scanner.isTorchOn, isFalse);
      expect(fake.isRunning, isFalse);
      expect(fake.hasListeners, isFalse);
    });

    test('dispose releases the camera', () async {
      final scanner = CardScannerController();
      await scanner.start();
      scanner.dispose();
      await settle();
      expect(fake.isRunning, isFalse);
    });

    test(
      'dispose during the permission check never starts the camera',
      () async {
        final scanner = CardScannerController();
        final starting = scanner.start();
        scanner.dispose();
        await starting;
        expect(fake.calls, isNot(contains('start')));
        expect(fake.isRunning, isFalse);
      },
    );

    test('an idle controller leaves the platform alone', () async {
      CardScannerController().dispose();
      await settle();
      expect(fake.calls, isEmpty);
    });

    test('opens the app settings', () async {
      expect(await controller().openAppSettings(), isTrue);
      expect(fake.settingsOpened, 1);
    });
  });
}

final class _NumberOnlyPolicy implements ScanPolicy {
  const _NumberOnlyPolicy();

  @override
  bool isComplete(ScanProgress progress, Duration now) =>
      progress.number.isLocked;
}
