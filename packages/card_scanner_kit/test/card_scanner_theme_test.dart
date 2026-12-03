import 'package:card_scanner_kit/src/presentation/card_scanner_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<ResolvedCardScannerTheme> resolve(
    WidgetTester tester, {
    CardScannerTheme? appTheme,
    CardScannerTheme? override,
  }) async {
    late ResolvedCardScannerTheme resolved;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [?appTheme]),
        home: Builder(
          builder: (context) {
            resolved = ResolvedCardScannerTheme.of(context, override);
            return const SizedBox();
          },
        ),
      ),
    );
    return resolved;
  }

  testWidgets('has defaults for the dark camera background', (tester) async {
    final theme = await resolve(tester);
    expect(theme.backgroundColor, const Color(0xFF000000));
    expect(theme.guideColor, const Color(0xFFFFFFFF));
    expect(theme.guideLockedColor, const Color(0xFF34D399));
    expect(theme.guideRadius, 16);
    expect(theme.hintTextStyle.color, const Color(0xFFFFFFFF));
    expect(theme.chipLockedForegroundColor, const Color(0xFF0B1F17));
  });

  testWidgets('the widget override beats the app theme', (tester) async {
    final theme = await resolve(
      tester,
      appTheme: const CardScannerTheme(
        guideColor: Colors.amber,
        guideRadius: 4,
      ),
      override: const CardScannerTheme(
        guideColor: Colors.pink,
        hintTextStyle: TextStyle(fontSize: 20),
      ),
    );
    expect(theme.guideColor, Colors.pink);
    expect(theme.guideRadius, 4);
    expect(theme.hintTextStyle.fontSize, 20);
    expect(theme.hintTextStyle.color, const Color(0xFFFFFFFF));
  });

  testWidgets('reads the extension from the app theme', (tester) async {
    late CardScannerTheme? found;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const [CardScannerTheme(scrimColor: Colors.red)],
        ),
        home: Builder(
          builder: (context) {
            found = CardScannerTheme.maybeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(found?.scrimColor, Colors.red);
  });

  testWidgets('picks a readable chip colour on dark locked colours', (
    tester,
  ) async {
    final theme = await resolve(
      tester,
      override: const CardScannerTheme(guideLockedColor: Color(0xFF1E3A8A)),
    );
    expect(theme.chipLockedForegroundColor, const Color(0xFFFFFFFF));
  });

  test('copies, merges and interpolates', () {
    const a = CardScannerTheme(guideRadius: 10, guideColor: Colors.white);
    const b = CardScannerTheme(guideRadius: 20, guideColor: Colors.black);
    expect(a.copyWith(guideRadius: 12).guideRadius, 12);
    expect(a.copyWith(guideRadius: 12).guideColor, Colors.white);
    expect(a.merge(const CardScannerTheme(guideRadius: 3)).guideRadius, 3);
    expect(
      a.merge(const CardScannerTheme(guideRadius: 3)).guideColor,
      Colors.white,
    );
    expect(a.merge(null), a);
    expect(a.lerp(b, 0.5).guideRadius, 15);
    expect(a.lerp(null, 0.5), a);
    expect(
      a,
      const CardScannerTheme(guideRadius: 10, guideColor: Colors.white),
    );
    expect(a.hashCode, a.copyWith().hashCode);
  });
}
