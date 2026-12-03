import 'dart:async';

import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:card_scanner_kit_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixtures.dart';

void main() {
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

  Future<void> pumpView(
    WidgetTester tester,
    CardScannerController controller, {
    CardScannerOverlayBuilder? overlayBuilder,
    bool autoStart = true,
    TextDirection textDirection = TextDirection.ltr,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: textDirection,
          child: Scaffold(
            body: CardScannerView(
              controller: controller,
              overlayBuilder: overlayBuilder,
              autoStart: autoStart,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> emit(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      fake.emitLines(cardFront);
      await tester.pump();
    }
    await tester.pump();
  }

  testWidgets('starts the controller and shows the camera', (tester) async {
    final scanner = controller();
    await pumpView(tester, scanner);

    expect(scanner.value, isA<CardScanScanning>());
    final texture = tester.widget<Texture>(find.byType(Texture));
    expect(texture.textureId, portraitPreview.textureId);
    expect(find.text('Fit the card inside the frame'), findsOneWidget);
    for (final label in ['Card number', 'Expiry date', 'Cardholder name']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('tells the controller where the card frame is', (tester) async {
    await pumpView(tester, controller());
    final region = fake.regionOfInterest!;
    expect(region.left, greaterThan(0));
    expect(region.left + region.width, lessThan(1));
    expect(region.width, greaterThan(0.8), reason: 'the guide is 88% wide');
    expect(region.top, greaterThan(0.2));
    expect(region.top + region.height, lessThan(0.6));
  });

  testWidgets('leaves an idle controller alone without autoStart', (
    tester,
  ) async {
    final scanner = controller();
    await pumpView(tester, scanner, autoStart: false);
    expect(scanner.value, isA<CardScanIdle>());
    expect(fake.calls, isEmpty);
    expect(find.byType(Texture), findsNothing);
  });

  testWidgets('gives a custom overlay the state and the card frame', (
    tester,
  ) async {
    final states = <CardScanState>[];
    Rect? frame;
    await pumpView(
      tester,
      controller(),
      overlayBuilder: (context, state, cardRect) {
        states.add(state);
        frame = cardRect;
        return const Text('custom');
      },
    );
    await emit(tester, 1);

    expect(find.text('custom'), findsOneWidget);
    expect(find.text('Fit the card inside the frame'), findsNothing);
    expect(states.last.progress?.number.value?.last4, '4242');
    expect(frame!.center.dx, closeTo(195, 1e-9));
    expect(
      frame!.width / frame!.height,
      closeTo(PreviewGeometry.cardAspectRatio, 1e-9),
    );
  });

  testWidgets('shows what was read and which fields are confirmed', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpView(tester, controller());

    await emit(tester, 1);
    expect(find.text('Hold still…'), findsOneWidget);
    expect(find.text('•••• 4242'), findsOneWidget);
    expect(find.text('08/29'), findsOneWidget);
    expect(find.text('JANE DOE'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Card number, ending 4 2 4 2'),
      findsOneWidget,
    );

    await emit(tester, 2);
    expect(find.text('Number read. Hold still for the rest…'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Card number, ending 4 2 4 2, read'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Cardholder name, JANE DOE'),
      findsOneWidget,
      reason: 'the name needs 5 frames',
    );
    semantics.dispose();
  });

  testWidgets('announces each confirmed field and the completed scan', (
    tester,
  ) async {
    await pumpView(tester, controller());
    await emit(tester, 3);
    expect(tester.takeAnnouncements().map((a) => a.message), [
      'Card number read',
      'Expiry date read',
    ]);
    await emit(tester, 2);
    expect(tester.takeAnnouncements().map((a) => a.message), ['Card scanned']);
  });

  testWidgets('explains a missing permission and asks again', (tester) async {
    fake
      ..permission = ScannerPermissionStatus.denied
      ..permissionAfterRequest = ScannerPermissionStatus.denied;
    final scanner = controller();
    await pumpView(tester, scanner);
    expect(find.text('Camera access needed'), findsOneWidget);
    expect(find.byType(Texture), findsNothing);

    fake.permissionAfterRequest = ScannerPermissionStatus.granted;
    await tester.tap(find.text('Allow camera'));
    await tester.pump();
    await tester.pump();
    expect(scanner.value, isA<CardScanScanning>());
    expect(find.text('Camera access needed'), findsNothing);
  });

  testWidgets('opens Settings and starts when the user comes back', (
    tester,
  ) async {
    fake.permission = ScannerPermissionStatus.permanentlyDenied;
    final scanner = controller();
    await pumpView(tester, scanner);
    expect(find.text('Camera access is off'), findsOneWidget);

    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(fake.settingsOpened, 1);

    fake.permission = ScannerPermissionStatus.granted;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(scanner.value, isA<CardScanScanning>());
    expect(fake.calls.where((call) => call == 'requestPermission'), isEmpty);
  });

  testWidgets('shows a restriction without an action', (tester) async {
    fake.permission = ScannerPermissionStatus.restricted;
    await pumpView(tester, controller());
    expect(find.text('Camera restricted'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('offers to try again after a timeout', (tester) async {
    final scanner = controller(
      options: const CardScanOptions(timeout: Duration(seconds: 2)),
    );
    await pumpView(tester, scanner);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t read the card'), findsOneWidget);
    expect(find.byType(Texture), findsOneWidget, reason: 'camera kept');

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(scanner.value, isA<CardScanScanning>());
    expect(find.text('Couldn’t read the card'), findsNothing);
    // The countdown restarted; stop it before the test ends. stop() cancels
    // it synchronously; its future completes outside the test's fake time.
    unawaited(scanner.stop());
    await tester.pump();
  });

  testWidgets('offers another scan after an expired card', (tester) async {
    final scanner = controller(
      options: const CardScanOptions(acceptExpired: false),
      now: DateTime(2030),
    );
    await pumpView(tester, scanner);
    await emit(tester, 5);
    await tester.pumpAndSettle();
    expect(find.text('This card has expired'), findsOneWidget);

    await tester.tap(find.text('Scan another card'));
    await tester.pump();
    expect(scanner.value, isA<CardScanScanning>());
    expect(fake.isPaused, isFalse);
  });

  testWidgets('offers to restart the camera after it fails', (tester) async {
    final scanner = controller();
    await pumpView(tester, scanner);
    fake.emitError(
      const CardScannerException(ScannerErrorCode.cameraUnavailable),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Camera unavailable'), findsOneWidget);
    expect(find.byType(Texture), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(scanner.value, isA<CardScanScanning>());
  });

  testWidgets('lays out right to left', (tester) async {
    await pumpView(tester, controller(), textDirection: TextDirection.rtl);
    await emit(tester, 3);
    expect(tester.takeException(), isNull);
    final number = tester.widget<Text>(find.text('•••• 4242'));
    expect(number.textDirection, TextDirection.ltr);
    expect(fake.regionOfInterest, isNotNull);
  });

  testWidgets('follows a new controller', (tester) async {
    final first = controller();
    final second = controller();
    await pumpView(tester, first);
    await tester.pumpWidget(
      MaterialApp(home: CardScannerView(controller: second, autoStart: false)),
    );
    await tester.pump();
    expect(second.value, isA<CardScanIdle>());
    await second.start();
    await tester.pump();
    await tester.pump();
    expect(find.text('Fit the card inside the frame'), findsOneWidget);
  });
}
