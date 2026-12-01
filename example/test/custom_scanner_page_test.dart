import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_example/app/example_settings.dart';
import 'package:card_scanner_plus_example/custom/custom_overlay.dart';
import 'package:card_scanner_plus_example/custom/custom_scanner_page.dart';
import 'package:card_scanner_plus_example/result/result_page.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_support.dart';

void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  Future<void> pumpPage(
    WidgetTester tester, {
    ExampleSettings settings = const ExampleSettings(),
  }) async {
    usePhoneScreen(tester);
    final notifier = ValueNotifier(settings);
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      withSettings(const CustomScannerPage(), settings: notifier),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> emit(WidgetTester tester, int frames) async {
    for (var i = 0; i < frames; i++) {
      fake.emitLines(cardFront);
      await tester.pump();
    }
  }

  testWidgets('draws its own overlay over the camera', (tester) async {
    await pumpPage(tester);
    expect(fake.isRunning, isTrue);
    expect(find.byType(Texture), findsOneWidget);
    expect(find.byType(CardScannerOverlay), findsNothing);
    expect(find.text('Hold your card inside the frame'), findsOneWidget);
    expect(find.text('Reading your card'), findsOneWidget);
    expect(find.text('Looking…'), findsNWidgets(3));
    expect(find.text('Expiry date · optional'), findsOneWidget);
  });

  testWidgets('fills in the checklist and offers the card', (tester) async {
    await pumpPage(tester);
    await emit(tester, 3);
    expect(find.text('•••• •••• •••• 4242'), findsOneWidget);
    expect(find.text('08/29'), findsOneWidget);
    expect(find.text('Almost there…'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));

    await emit(tester, 2);
    await tester.pumpAndSettle();
    expect(find.text('Card read'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));

    await tester.tap(find.text('Use this card'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.text('Custom scanner'), findsOneWidget, reason: 'the source');
  });

  testWidgets('scans again from the overlay', (tester) async {
    await pumpPage(tester);
    await emit(tester, 5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan again'));
    await tester.pumpAndSettle();
    expect(find.text('Reading your card'), findsOneWidget);
    expect(fake.isPaused, isFalse);
  });

  testWidgets('uses the required fields from the settings', (tester) async {
    await pumpPage(
      tester,
      settings: const ExampleSettings(requireExpiry: true),
    );
    expect(find.text('Expiry date'), findsOneWidget);
    expect(find.text('Expiry date · optional'), findsNothing);
    expect(find.text('Cardholder name · optional'), findsOneWidget);
  });

  testWidgets('falls back to the library overlay for failures', (tester) async {
    fake.permission = ScannerPermissionStatus.permanentlyDenied;
    await pumpPage(tester);
    expect(find.byType(CardScannerOverlay), findsOneWidget);
    expect(find.text('Camera access is off'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  test('weighs the number as half of the progress', () {
    const fields = CardField.values;
    expect(CustomOverlay.progressOf(const CardScanIdle(), fields), 0);
    expect(
      CustomOverlay.progressOf(
        CardScanCompleted(
          ScannedCard(
            number: CardNumber('4242424242424242'),
            layout: CardNumberLayout.row,
            numberConfidence: 1,
          ),
        ),
        fields,
      ),
      1,
    );
  });
}
