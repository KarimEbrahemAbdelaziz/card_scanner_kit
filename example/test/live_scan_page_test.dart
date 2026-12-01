import 'package:card_scanner_plus_example/live_scan/debug_overlay_painter.dart';
import 'package:card_scanner_plus_example/live_scan/live_scan_page.dart';
import 'package:card_scanner_plus_example/live_scan/result_sheet.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter/material.dart';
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

/// A card front as the platform would report it.
final _front = [
  _line('4242 4242 4242 4242', 0.1, 0.35, 0.8, 0.04),
  _line('VALID THRU 08/29', 0.4, 0.41, 0.3, 0.015),
  _line('JANE DOE', 0.1, 0.45, 0.3, 0.03),
];

void main() {
  late FakeCardScannerPlatform fake;
  late CardScannerPlatform original;

  setUp(() {
    original = CardScannerPlatform.instance;
    // iOS reports a portrait preview: the camera frame is already upright.
    fake = FakeCardScannerPlatform(
      preview: const ScannerPreview(
        textureId: 1,
        width: 1080,
        height: 1920,
        hasTorch: true,
      ),
    );
    CardScannerPlatform.instance = fake;
  });

  tearDown(() {
    CardScannerPlatform.instance = original;
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1179, 2556)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LiveScanPage()));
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

    expect(find.byType(ResultSheet), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsWidgets);
    expect(find.text('JANE DOE'), findsWidgets);
    expect(find.text('08/29'), findsWidgets);
    expect(fake.isPaused, isTrue, reason: 'recognition pauses on the result');

    await tester.tap(find.text('Show full number'));
    await tester.pumpAndSettle();
    expect(find.text('4242 4242 4242 4242'), findsOneWidget);

    await tester.tap(find.text('Scan again'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultSheet), findsNothing);
    expect(fake.isPaused, isFalse);
  });

  testWidgets('shows live progress before the scan completes', (tester) async {
    await pumpPage(tester);
    fake.emitLines(_front);
    await tester.pump();
    await tester.pump();
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('Hold still…'), findsOneWidget);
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
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    expect(fake.isRunning, isFalse);
  });
}
