import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:card_scanner_kit_example/app/example_settings.dart';
import 'package:card_scanner_kit_example/settings/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_support.dart';

void main() {
  group('ExampleSettings', () {
    test('the defaults are the library defaults', () {
      final options = const ExampleSettings().toScanOptions();
      expect(options, CardScanOptions.standard);
    });

    test('maps every setting to the scan options', () {
      const settings = ExampleSettings(
        requireExpiry: true,
        validation: CardValidation.lenient,
        timeout: ScanTimeout.medium,
        acceptExpired: false,
        cardOrientation: CardOrientation.portrait,
        restrictToGuide: false,
        resolution: CameraResolution.veryHigh,
        haptics: false,
      );
      final options = settings.toScanOptions();
      expect(options.requiredFields, {CardField.number, CardField.expiry});
      expect(options.optionalFields, {CardField.holderName});
      expect(options.validation, CardValidation.lenient);
      expect(options.timeout, const Duration(seconds: 30));
      expect(options.acceptExpired, isFalse);
      expect(options.cardOrientation, CardOrientation.portrait);
      expect(options.restrictToGuide, isFalse);
      expect(options.resolution, CameraResolution.veryHigh);
      expect(options.haptics, isFalse);
    });

    test('requiring every field leaves nothing optional', () {
      final options = const ExampleSettings(
        requireExpiry: true,
        requireName: true,
      ).toScanOptions();
      expect(options.optionalFields, isEmpty);
      expect(options.fields, CardField.values);
    });

    test('styles the scanner only when asked', () {
      final scheme = ColorScheme.fromSeed(seedColor: Colors.indigo);
      expect(const ExampleSettings().scannerTheme(scheme), isNull);
      final theme = const ExampleSettings(
        brandedScanner: true,
      ).scannerTheme(scheme)!;
      expect(theme.guideLockedColor, scheme.primaryFixed);
      expect(
        theme.chipBackgroundColor,
        scheme.onPrimaryFixedVariant.withValues(alpha: 0.85),
      );
      expect(theme.guideRadius, 24);
    });

    test('copies and compares by value', () {
      const settings = ExampleSettings();
      expect(settings.copyWith(), settings);
      expect(settings.copyWith(haptics: false), isNot(settings));
      expect(settings.copyWith().hashCode, settings.hashCode);
    });
  });

  group('SettingsPage', () {
    testWidgets('changes the settings', (tester) async {
      usePhoneScreen(tester);
      final settings = ValueNotifier(const ExampleSettings());
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        withSettings(const SettingsPage(), settings: settings),
      );

      await tester.tap(find.text('Require the expiry date'));
      await tester.pump();
      expect(settings.value.requireExpiry, isTrue);

      await tester.tap(find.text('Lenient'));
      await tester.pump();
      expect(settings.value.validation, CardValidation.lenient);
      expect(
        find.text('No Luhn check; exact grouping and 5 agreeing frames'),
        findsOneWidget,
      );

      await tester.tap(find.text('30 s'));
      await tester.pump();
      expect(settings.value.timeout, ScanTimeout.medium);

      await tester.scrollUntilVisible(find.text('Vertical'), 200);
      await tester.tap(find.text('Vertical'));
      await tester.pump();
      expect(settings.value.cardOrientation, CardOrientation.portrait);

      await tester.scrollUntilVisible(find.text('Dark'), 200);
      await tester.tap(find.text('Dark'));
      await tester.pump();
      expect(settings.value.themeMode, ThemeMode.dark);

      await tester.scrollUntilVisible(find.text('Scanner in app colours'), 200);
      await tester.tap(find.text('Scanner in app colours'));
      await tester.pump();
      expect(settings.value.brandedScanner, isTrue);
    });
  });
}
