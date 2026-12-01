import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_example/app/app_theme.dart';
import 'package:card_scanner_plus_example/app/example_settings.dart';
import 'package:card_scanner_plus_example/app/settings_scope.dart';
import 'package:card_scanner_plus_example/custom/checklist_panel.dart';
import 'package:card_scanner_plus_example/custom/custom_scanner_page.dart';
import 'package:card_scanner_plus_example/debug/debug_overlay.dart';
import 'package:card_scanner_plus_example/debug/debug_scanner_page.dart';
import 'package:card_scanner_plus_example/debug/field_tile.dart';
import 'package:card_scanner_plus_example/debug/scan_panel.dart';
import 'package:card_scanner_plus_example/home/hero_card.dart';
import 'package:card_scanner_plus_example/home/home_action.dart';
import 'package:card_scanner_plus_example/home/home_page.dart';
import 'package:card_scanner_plus_example/photo/photo_scan_page.dart';
import 'package:card_scanner_plus_example/photo/sample_card_tile.dart';
import 'package:card_scanner_plus_example/result/card_face.dart';
import 'package:card_scanner_plus_example/result/result_page.dart';
import 'package:card_scanner_plus_example/settings/settings_page.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_support.dart';

/// Golden images of every example screen, in light and dark mode, on a
/// 393 × 852 phone.
///
/// The test font draws glyphs as boxes and the camera texture renders
/// nothing, so the images pin layout, colours and components. Update them
/// with `flutter test --update-goldens test/goldens_test.dart`.
void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen,
    Brightness brightness,
  ) async {
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = ValueNotifier(const ExampleSettings());
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      SettingsScope(
        settings: settings,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: brightness == Brightness.light
              ? AppTheme.light()
              : AppTheme.dark(),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> emit(WidgetTester tester, int frames) async {
    for (var i = 0; i < frames; i++) {
      fake.emitLines(cardFront);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> expectGolden(String name, Brightness brightness) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/${name}_${brightness.name}.png'),
  );

  for (final brightness in Brightness.values) {
    group(brightness.name, () {
      testWidgets('home', (tester) async {
        await pumpScreen(tester, const HomePage(), brightness);
        expect(find.byType(HeroCard), findsOneWidget);
        expect(find.byType(HomeAction), findsNWidgets(3));
        await expectGolden('home', brightness);
      });

      testWidgets('result', (tester) async {
        final card = ScannedCard(
          number: CardNumber('5081 6000 2468 0132'),
          layout: CardNumberLayout.column,
          numberConfidence: 0.93,
          expiry: CardExpiry(11, 2028),
          expiryConfidence: 0.8,
          holderName: 'SARA ALI',
          holderNameConfidence: 0.66,
        );
        await pumpScreen(tester, ResultPage(card: card), brightness);
        expect(find.byType(CardFace), findsOneWidget);
        await expectGolden('result', brightness);
      });

      testWidgets('scan a photo', (tester) async {
        await pumpScreen(tester, const PhotoScanPage(), brightness);
        expect(find.byType(SampleCardTile), findsNWidgets(4));
        await expectGolden('photo', brightness);
      });

      testWidgets('settings', (tester) async {
        await pumpScreen(tester, const SettingsPage(), brightness);
        await expectGolden('settings', brightness);
      });

      testWidgets('custom scanner, halfway', (tester) async {
        await pumpScreen(tester, const CustomScannerPage(), brightness);
        await emit(tester, 3);
        expect(find.byType(ChecklistPanel), findsOneWidget);
        await expectGolden('custom_scanner', brightness);
      });

      testWidgets('debug scanner with field boxes', (tester) async {
        await pumpScreen(tester, const DebugScannerPage(), brightness);
        await tester.tap(find.widgetWithText(FilterChip, 'Fields'));
        await emit(tester, 2);
        expect(find.byType(DebugOverlay), findsOneWidget);
        expect(find.byType(ScanPanel), findsOneWidget);
        expect(find.byType(FieldTile), findsNWidgets(3));
        await expectGolden('debug_scanner', brightness);
      });
    });
  }
}
