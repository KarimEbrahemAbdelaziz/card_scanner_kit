import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_example/app/example_settings.dart';
import 'package:card_scanner_plus_example/custom/custom_scanner_page.dart';
import 'package:card_scanner_plus_example/debug/debug_scanner_page.dart';
import 'package:card_scanner_plus_example/main.dart';
import 'package:card_scanner_plus_example/photo/photo_scan_page.dart';
import 'package:card_scanner_plus_example/result/result_page.dart';
import 'package:card_scanner_plus_example/settings/settings_page.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_support.dart';

void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  Future<void> pumpApp(
    WidgetTester tester, {
    ExampleSettings settings = const ExampleSettings(),
  }) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(ExampleApp(initialSettings: settings));
  }

  testWidgets('boots to the home screen', (tester) async {
    await pumpApp(tester);
    expect(find.text('Card Scanner Plus'), findsOneWidget);
    expect(find.text('Scan a card'), findsOneWidget);
    expect(find.text('Scan a photo'), findsOneWidget);
    expect(find.text('Custom scanner'), findsOneWidget);
    expect(find.text('Debug scanner'), findsOneWidget);
  });

  testWidgets('scans with the library page and shows the result', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Scan a card'));
    await tester.pumpAndSettle();
    expect(find.byType(CardScannerPage), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      fake.emitLines(cardFront);
      await tester.pump();
    }
    await tester.pump(CardScannerPage.successDelay);
    await tester.pumpAndSettle();

    expect(find.byType(CardScannerPage), findsNothing);
    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(fake.isRunning, isFalse);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Scan a card'), findsOneWidget);
  });

  testWidgets('passes the settings to the library page', (tester) async {
    await pumpApp(
      tester,
      settings: const ExampleSettings(
        requireExpiry: true,
        timeout: ScanTimeout.short,
        brandedScanner: true,
      ),
    );
    await tester.tap(find.text('Scan a card'));
    await tester.pumpAndSettle();
    final page = tester.widget<CardScannerPage>(find.byType(CardScannerPage));
    expect(page.options.requiredFields, contains(CardField.expiry));
    expect(page.options.timeout, const Duration(seconds: 15));
    expect(page.theme, isNotNull);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('reports a failed scan', (tester) async {
    fake.permission = ScannerPermissionStatus.restricted;
    await pumpApp(tester);
    await tester.tap(find.text('Scan a card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('A device policy blocks the camera.'), findsOneWidget);
  });

  testWidgets('opens every screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final screens = <String, Type>{
      'Scan a photo': PhotoScanPage,
      'Custom scanner': CustomScannerPage,
      'Debug scanner': DebugScannerPage,
    };
    for (final MapEntry(key: title, value: type) in screens.entries) {
      await tester.scrollUntilVisible(find.text(title), 100);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.byType(type), findsOneWidget, reason: title);
      Navigator.of(tester.element(find.byType(type))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('switches to the dark theme from the settings', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Dark'), 200);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(SettingsPage))).brightness,
      Brightness.dark,
    );
  });
}
