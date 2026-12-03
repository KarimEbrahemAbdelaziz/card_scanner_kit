import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:card_scanner_kit_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fixtures.dart';

void main() {
  late FakeCardScannerPlatform fake;

  setUp(() => fake = installFakePlatform());

  /// Opens the scanner from a host app; [outcome] holds the result once
  /// the page closes.
  Future<List<CardScanOutcome>> openScanner(
    WidgetTester tester, {
    CardScanOptions options = CardScanOptions.standard,
    CardScannerStrings strings = const CardScannerStrings(),
  }) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final outcomes = <CardScanOutcome>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await CardScanner.scan(
                context,
                options: options,
                strings: strings,
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return outcomes;
  }

  Future<void> emit(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      fake.emitLines(cardFront);
      await tester.pump();
    }
  }

  testWidgets('returns the scanned card', (tester) async {
    final outcomes = await openScanner(tester);
    expect(find.byType(CardScannerPage), findsOneWidget);
    expect(find.text('Scan card'), findsOneWidget);
    expect(fake.isRunning, isTrue);

    await emit(tester, 5);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Card scanned'), findsOneWidget);
    expect(outcomes, isEmpty, reason: 'the confirmed frame shows briefly');

    await tester.pump(CardScannerPage.successDelay);
    await tester.pumpAndSettle();
    final card = (outcomes.single as CardScanSuccess).card;
    expect(card.number.digits, '4242424242424242');
    expect(card.holderName, 'JANE DOE');
    expect(find.byType(CardScannerPage), findsNothing);
    expect(fake.isRunning, isFalse, reason: 'closing stops the camera');
  });

  testWidgets('returns cancelled when closed', (tester) async {
    final outcomes = await openScanner(tester);
    await emit(tester, 2);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(outcomes.single, const CardScanCancelled());
    expect(fake.isRunning, isFalse);
  });

  testWidgets('returns cancelled on system back', (tester) async {
    final outcomes = await openScanner(tester);
    final navigator = Navigator.of(
      tester.element(find.byType(CardScannerView)),
    );
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(outcomes.single, const CardScanCancelled());
  });

  testWidgets('returns the failure it shows when closed', (tester) async {
    fake.permission = ScannerPermissionStatus.permanentlyDenied;
    final outcomes = await openScanner(tester);
    expect(find.text('Camera access is off'), findsOneWidget);
    expect(find.byTooltip('Turn torch on'), findsNothing);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    final error = (outcomes.single as CardScanFailure).error;
    expect(error, isA<CardScanPermissionDenied>());
  });

  testWidgets('closes with a timeout failure', (tester) async {
    final outcomes = await openScanner(
      tester,
      options: const CardScanOptions(timeout: Duration(seconds: 3)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final error = (outcomes.single as CardScanFailure).error;
    expect(error, isA<CardScanTimeout>());
    expect(fake.isRunning, isFalse);
  });

  testWidgets('turns the torch on and off', (tester) async {
    await openScanner(tester);
    await tester.tap(find.byTooltip('Turn torch on'));
    await tester.pump();
    expect(fake.isTorchOn, isTrue);
    expect(find.byTooltip('Turn torch off'), findsOneWidget);

    await tester.tap(find.byTooltip('Turn torch off'));
    await tester.pump();
    expect(fake.isTorchOn, isFalse);
  });

  testWidgets('hides the torch button without a torch', (tester) async {
    fake.preview = const ScannerPreview(
      textureId: 1,
      width: 1080,
      height: 1920,
    );
    await openScanner(tester);
    expect(find.byTooltip('Turn torch on'), findsNothing);
  });

  testWidgets('switches to a vertical card', (tester) async {
    await openScanner(tester);
    final landscape = fake.regionOfInterest!;

    await tester.tap(find.byTooltip('Switch to a vertical card'));
    await tester.pumpAndSettle();
    expect(find.text('Fit the vertical card inside the frame'), findsOneWidget);
    expect(find.byTooltip('Switch to a horizontal card'), findsOneWidget);
    final portrait = fake.regionOfInterest!;
    expect(portrait.width, lessThan(landscape.width));
    expect(portrait.height, greaterThan(landscape.height));
  });

  testWidgets('uses custom strings', (tester) async {
    await openScanner(
      tester,
      strings: const CardScannerStrings(
        title: 'Escanear tarjeta',
        hint: 'Coloca la tarjeta en el marco',
        close: 'Cerrar',
      ),
    );
    expect(find.text('Escanear tarjeta'), findsOneWidget);
    expect(find.text('Coloca la tarjeta en el marco'), findsOneWidget);
    expect(find.byTooltip('Cerrar'), findsOneWidget);
  });

  testWidgets('pushes on the root navigator by default', (tester) async {
    final nested = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          key: nested,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => TextButton(
              onPressed: () => CardScanner.scan(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final route = ModalRoute.of(tester.element(find.byType(CardScannerView)))!;
    expect(route.navigator, isNot(nested.currentState));
    expect(route.settings.name, 'card_scanner');
  });
}
