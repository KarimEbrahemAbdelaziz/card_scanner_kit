import 'package:card_scanner_kit_example/app/app_theme.dart';
import 'package:card_scanner_kit_example/app/example_settings.dart';
import 'package:card_scanner_kit_example/app/settings_scope.dart';
import 'package:card_scanner_kit_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A recognized line with confidence 0.9.
RecognizedTextLine line(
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

/// A card front as the platform would report it in a portrait frame. The
/// number and expiry lock after 3 frames, the name after 5.
final cardFront = [
  line('4242 4242 4242 4242', 0.1, 0.35, 0.8, 0.04),
  line('VALID THRU 08/29', 0.4, 0.41, 0.3, 0.015),
  line('JANE DOE', 0.1, 0.45, 0.3, 0.03),
];

/// Installs a fake platform with an upright portrait preview and a torch,
/// and restores the real one after the test.
FakeCardScannerPlatform installFakePlatform() {
  final original = CardScannerPlatform.instance;
  final fake = FakeCardScannerPlatform(
    preview: const ScannerPreview(
      textureId: 1,
      width: 1080,
      height: 1920,
      hasTorch: true,
    ),
  );
  CardScannerPlatform.instance = fake;
  addTearDown(() => CardScannerPlatform.instance = original);
  return fake;
}

/// Sizes the test view like an iPhone 15 (393 × 852 points).
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1179, 2556)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// [home] inside the example's settings scope and theme.
Widget withSettings(Widget home, {ValueNotifier<ExampleSettings>? settings}) =>
    SettingsScope(
      settings: settings ?? ValueNotifier(const ExampleSettings()),
      child: MaterialApp(theme: AppTheme.light(), home: home),
    );
