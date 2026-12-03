import 'package:card_scanner_kit_example/debug/debug_overlay_painter.dart';
import 'package:card_scanner_kit_example/debug/debug_scanner_page.dart';
import 'package:card_scanner_kit_example/result/result_page.dart';
import 'package:card_scanner_kit_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_support.dart';

final _front = cardFront;

void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  Future<void> pumpPage(WidgetTester tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(withSettings(const DebugScannerPage()));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('starts the camera and sends the card guide as the region', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(fake.isRunning, isTrue);
    expect(find.byType(Texture), findsOneWidget);
    expect(find.text('Fit the card inside the frame'), findsOneWidget);
    expect(fake.calls, contains('setRegionOfInterest'));
    final region = fake.regionOfInterest!;
    expect(region.width, greaterThan(0.5));
    expect(region.top, greaterThan(0));
  });

  testWidgets('scans a card and shows the masked result', (tester) async {
    await pumpPage(tester);
    for (var i = 0; i < 5; i++) {
      expect(fake.emitLines(_front), isTrue, reason: 'frame $i');
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsWidgets);
    expect(find.text('JANE DOE'), findsWidgets);
    expect(find.text('08/29'), findsWidgets);
    expect(fake.isPaused, isTrue, reason: 'recognition pauses on the result');

    await tester.tap(find.text('Show full number'));
    await tester.pumpAndSettle();
    expect(find.text('4242 4242 4242 4242'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Scan another card'), 200);
    await tester.tap(find.text('Scan another card'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultPage), findsNothing);
    expect(fake.isPaused, isFalse);
  });

  testWidgets('shows live progress before the scan completes', (tester) async {
    await pumpPage(tester);
    fake.emitLines(_front);
    await tester.pump();
    await tester.pump();
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('Hold still…'), findsOneWidget);
    expect(find.text('1/3'), findsNWidgets(2), reason: 'number and expiry');
    expect(find.text('1/5'), findsOneWidget, reason: 'the name needs 5');
  });

  testWidgets('hides the debug boxes until they are switched on', (
    tester,
  ) async {
    DebugOverlayPainter overlay() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<DebugOverlayPainter>()
        .single;

    await pumpPage(tester);
    fake.emitLines(_front);
    await tester.pump();
    await tester.pump();
    expect(overlay().step.result.number, isNotNull);
    expect(overlay().options.showFields, isFalse);
    expect(overlay().options.showLines, isFalse);
    expect(overlay().options.showText, isFalse);

    await tester.tap(find.widgetWithText(FilterChip, 'Fields'));
    await tester.pump();
    expect(overlay().options.showFields, isTrue);

    await tester.tap(find.widgetWithText(FilterChip, 'Text'));
    await tester.pump();
    expect(overlay().options.showText, isTrue);
    expect(
      overlay().options.showLines,
      isTrue,
      reason: 'text needs the line outlines',
    );
  });

  testWidgets('changes the scan options from the panel', (tester) async {
    await pumpPage(tester);
    final landscape = fake.regionOfInterest!;

    await tester.ensureVisible(
      find.widgetWithText(FilterChip, 'Portrait card'),
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Portrait card'));
    await tester.pump();
    await tester.pump();
    expect(fake.regionOfInterest!.height, greaterThan(landscape.height));

    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Full frame'));
    await tester.tap(find.widgetWithText(FilterChip, 'Full frame'));
    await tester.pump();
    await tester.pump();
    expect(fake.regionOfInterest, isNull);

    fake.emitLines(_front);
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(FilterChip, 'Lenient'));
    await tester.tap(find.widgetWithText(FilterChip, 'Lenient'));
    await tester.pump();
    expect(
      find.text('•••• •••• •••• 4242'),
      findsNothing,
      reason: 'votes reset',
    );
  });

  testWidgets('explains a permanently denied permission', (tester) async {
    fake.permission = ScannerPermissionStatus.permanentlyDenied;
    await pumpPage(tester);
    expect(find.text('Camera access is off'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    expect(fake.settingsOpened, 1);
    expect(fake.isRunning, isFalse);
  });

  testWidgets('reports a camera failure and retries', (tester) async {
    fake.startError = const CardScannerException(
      ScannerErrorCode.cameraUnavailable,
      'No camera',
    );
    await pumpPage(tester);
    expect(find.text('Camera unavailable'), findsOneWidget);

    fake.startError = null;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(fake.isRunning, isTrue);
  });

  testWidgets('stops the camera when the page closes', (tester) async {
    await pumpPage(tester);
    await tester.pumpWidget(withSettings(const SizedBox()));
    await tester.pump();
    expect(fake.isRunning, isFalse);
  });
}
