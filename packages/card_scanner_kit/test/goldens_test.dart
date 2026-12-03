import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:card_scanner_kit_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixtures.dart';

/// Golden images of the default scanner UI on a 390 × 844 phone.
///
/// The test font draws every glyph as a box, and the camera texture renders
/// nothing, so the images show layout, colours and the card frame. Update
/// them with `flutter test --update-goldens test/goldens_test.dart`.
void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  void phone(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    CardScanOptions options = CardScanOptions.standard,
  }) async {
    phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: CardScannerPage(options: options),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> emit(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      fake.emitLines(cardFront);
      await tester.pump();
    }
  }

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  testWidgets('searching', (tester) async {
    await pumpPage(tester);
    await expectGolden('scanner_searching');
  });

  testWidgets('number and expiry confirmed, name pending', (tester) async {
    await pumpPage(tester);
    await emit(tester, 3);
    await tester.pumpAndSettle();
    await expectGolden('scanner_reading');
  });

  testWidgets('completed', (tester) async {
    await pumpPage(tester);
    await emit(tester, 5);
    // Let the frame turn green, but stay before the page closes.
    await tester.pump(const Duration(milliseconds: 300));
    await expectGolden('scanner_completed');
    await tester.pump(CardScannerPage.successDelay);
  });

  testWidgets('vertical card', (tester) async {
    await pumpPage(
      tester,
      options: const CardScanOptions(cardOrientation: CardOrientation.portrait),
    );
    await emit(tester, 1);
    await tester.pumpAndSettle();
    await expectGolden('scanner_portrait');
  });

  testWidgets('camera access off', (tester) async {
    fake.permission = ScannerPermissionStatus.permanentlyDenied;
    await pumpPage(tester);
    await expectGolden('scanner_permission_denied');
  });

  testWidgets('expired card', (tester) async {
    phone(tester);
    final controller = CardScannerController(
      options: const CardScanOptions(acceptExpired: false),
      clock: () => DateTime(2030),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: CardScannerView(controller: controller)),
      ),
    );
    await tester.pump();
    await emit(tester, 5);
    await tester.pumpAndSettle();
    await expectGolden('scanner_expired');
  });

  testWidgets('custom theme', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.deepPurple,
          extensions: const [
            CardScannerTheme(
              backgroundColor: Color(0xFF1E1B4B),
              scrimColor: Color(0xB31E1B4B),
              guideLockedColor: Color(0xFFFBBF24),
              guideRadius: 4,
              guideCornerWidth: 6,
              chipBackgroundColor: Color(0xFF312E81),
            ),
          ],
        ),
        home: const CardScannerPage(),
      ),
    );
    await tester.pumpAndSettle();
    await emit(tester, 3);
    await tester.pumpAndSettle();
    await expectGolden('scanner_custom_theme');
  });
}
