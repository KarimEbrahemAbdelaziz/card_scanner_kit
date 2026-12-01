import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Runs a live camera session on a device, an emulator or a simulator with a
/// camera. Grant camera access first, or the test skips:
///
/// ```sh
/// flutter install -d emulator-5554
/// adb shell pm grant dev.cardscannerplus.card_scanner_plus_example android.permission.CAMERA
/// flutter test integration_test/camera_session_test.dart -d emulator-5554
/// ```
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('runs a live camera session', (tester) async {
    final permission = await CardScannerPlatform.instance.checkPermission();
    if (permission != ScannerPermissionStatus.granted) {
      markTestSkipped(
        'Camera permission is $permission; grant it to run this test.',
      );
      return;
    }

    final controller = CardScannerController();
    addTearDown(controller.dispose);
    final timestamps = <Duration>[];
    ScanStep? last;
    controller.addListener(() {
      if (controller.value case CardScanScanning(
        :final lastStep?,
      ) when !identical(lastStep, last)) {
        last = lastStep;
        timestamps.add(lastStep.frame.timestamp);
      }
    });

    Future<void> waitFor(bool Function() done, {int seconds = 15}) async {
      final deadline = DateTime.now().add(Duration(seconds: seconds));
      while (!done() && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }

    await controller.start();
    final state = controller.value;
    expect(state, isA<CardScanScanning>(), reason: '$state');
    final preview = state.preview!;
    expect(preview.width, greaterThan(0));
    expect(preview.height, greaterThan(0));

    await waitFor(() => timestamps.length >= 5);
    expect(timestamps.length, greaterThanOrEqualTo(5), reason: 'frames arrive');
    final frame = last!.frame;
    expect(frame.imageWidth, lessThan(frame.imageHeight), reason: 'upright');
    // The default cap is 10 frames per second.
    for (var i = 1; i < timestamps.length; i++) {
      expect(
        timestamps[i] - timestamps[i - 1],
        greaterThanOrEqualTo(const Duration(milliseconds: 95)),
      );
    }

    await controller.pause();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final whilePaused = timestamps.length;
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(timestamps.length, whilePaused, reason: 'no frames while paused');

    await controller.resume();
    await waitFor(() => timestamps.length > whilePaused);
    expect(
      timestamps.length,
      greaterThan(whilePaused),
      reason: 'frames resume',
    );

    if (controller.hasTorch) {
      await controller.setTorch(true);
      expect(controller.isTorchOn, isTrue);
      await controller.setTorch(false);
    }

    await controller.stop();
    expect(controller.value, isA<CardScanIdle>());
  });
}
