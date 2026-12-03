import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:card_scanner_kit_example/app/app_theme.dart';
import 'package:card_scanner_kit_example/app/example_app.dart';
import 'package:card_scanner_kit_example/app/example_settings.dart';
import 'package:card_scanner_kit_example/app/settings_scope.dart';
import 'package:card_scanner_kit_example/custom/checklist_panel.dart';
import 'package:card_scanner_kit_example/custom/custom_scanner_page.dart';
import 'package:card_scanner_kit_example/debug/debug_overlay.dart';
import 'package:card_scanner_kit_example/debug/debug_scanner_page.dart';
import 'package:card_scanner_kit_example/debug/field_tile.dart';
import 'package:card_scanner_kit_example/debug/scan_panel.dart';
import 'package:card_scanner_kit_example/home/hero_card.dart';
import 'package:card_scanner_kit_example/home/home_action.dart';
import 'package:card_scanner_kit_example/home/home_page.dart';
import 'package:card_scanner_kit_example/photo/photo_scan_page.dart';
import 'package:card_scanner_kit_example/photo/sample_card_tile.dart';
import 'package:card_scanner_kit_example/result/card_face.dart';
import 'package:card_scanner_kit_example/result/confidence_row.dart';
import 'package:card_scanner_kit_example/result/result_page.dart';
import 'package:card_scanner_kit_example/settings/choice_setting.dart';
import 'package:card_scanner_kit_example/settings/settings_page.dart';
import 'package:card_scanner_kit_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  final sampleCard = ScannedCard(
    number: CardNumber('5081 6000 2468 0132'),
    layout: CardNumberLayout.column,
    numberConfidence: 0.93,
    expiry: CardExpiry(11, 2028),
    expiryConfidence: 0.8,
    holderName: 'SARA ALI',
    holderNameConfidence: 0.66,
  );

  void phone(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(393, 852)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Scrolls the screen's list until [target] is on screen.
  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen,
    Brightness brightness,
  ) async {
    phone(tester);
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
        await pumpScreen(tester, ResultPage(card: sampleCard), brightness);
        expect(find.byType(CardFace), findsOneWidget);
        await expectGolden('result', brightness);
      });

      testWidgets('result, scrolled to the confidence', (tester) async {
        await pumpScreen(tester, ResultPage(card: sampleCard), brightness);
        await scrollTo(tester, find.widgetWithText(ConfidenceRow, 'Name'));
        expect(find.byType(ConfidenceRow), findsNWidgets(3));
        await expectGolden('result_confidence', brightness);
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

      testWidgets('settings, scrolled to the end', (tester) async {
        await pumpScreen(tester, const SettingsPage(), brightness);
        await scrollTo(tester, find.byType(ChoiceSetting<ThemeMode>));
        await expectGolden('settings_end', brightness);
      });

      testWidgets('app', (tester) async {
        phone(tester);
        await tester.pumpWidget(
          ExampleApp(
            initialSettings: ExampleSettings(
              themeMode: brightness == Brightness.light
                  ? ThemeMode.light
                  : ThemeMode.dark,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        await expectGolden('app', brightness);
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
