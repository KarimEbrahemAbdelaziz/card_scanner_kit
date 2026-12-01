import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_example/main.dart';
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
    fake = FakeCardScannerPlatform(
      preview: const ScannerPreview(textureId: 1, width: 1080, height: 1920),
    );
    CardScannerPlatform.instance = fake;
  });

  tearDown(() => CardScannerPlatform.instance = original);

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1179, 2556)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ExampleApp());
  }

  testWidgets('example app boots to its home screen', (tester) async {
    await pumpApp(tester);
    expect(find.text('Card Scanner Plus'), findsOneWidget);
    expect(find.text('Scan a card'), findsOneWidget);
    expect(find.text('Live scan with debug tools'), findsOneWidget);
  });

  testWidgets('scans with the library page and shows the result', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Scan a card'));
    await tester.pumpAndSettle();
    expect(find.byType(CardScannerPage), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      fake.emitLines(_front);
      await tester.pump();
    }
    await tester.pump(CardScannerPage.successDelay);
    await tester.pumpAndSettle();

    expect(find.byType(CardScannerPage), findsNothing);
    expect(find.text('Card scanned'), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(fake.isRunning, isFalse);
  });

  testWidgets('reports a failed scan', (tester) async {
    fake.permission = ScannerPermissionStatus.restricted;
    await pumpApp(tester);
    await tester.tap(find.text('Scan a card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Scan failed: permissionRestricted'), findsOneWidget);
  });
}
