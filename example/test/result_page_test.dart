import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:card_scanner_kit_example/result/result_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_support.dart';

void main() {
  final card = ScannedCard(
    number: CardNumber('5081 6000 2468 0132'),
    layout: CardNumberLayout.column,
    numberConfidence: 0.93,
    expiry: CardExpiry(11, 2028),
    expiryConfidence: 0.8,
    holderName: 'SARA ALI',
    holderNameConfidence: 0.66,
  );

  /// Opens the result page from a host and records how it closed.
  Future<List<ResultAction?>> open(
    WidgetTester tester,
    ScannedCard card,
  ) async {
    usePhoneScreen(tester);
    final actions = <ResultAction?>[];
    await tester.pumpWidget(
      withSettings(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => actions.add(
              await Navigator.of(context).push(
                MaterialPageRoute<ResultAction>(
                  builder: (context) => ResultPage(card: card, source: 'Test'),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return actions;
  }

  testWidgets('shows the card masked, and reveals it on request', (
    tester,
  ) async {
    await open(tester, card);
    expect(find.text('•••• •••• •••• 0132'), findsOneWidget);
    expect(find.text('5081 6000 2468 0132'), findsNothing);

    await tester.tap(find.text('Show full number'));
    await tester.pumpAndSettle();
    expect(find.text('5081 6000 2468 0132'), findsOneWidget);

    // Tapping the card hides it again.
    await tester.tap(find.text('5081 6000 2468 0132'));
    await tester.pumpAndSettle();
    expect(find.text('•••• •••• •••• 0132'), findsOneWidget);
  });

  testWidgets('lists the details and confidences', (tester) async {
    await open(tester, card);
    expect(find.text('mada'), findsWidgets);
    expect(find.text('Single column'), findsOneWidget);
    expect(find.text('11/28'), findsWidgets);
    expect(find.text('SARA ALI'), findsWidgets);
    expect(find.text('Passed'), findsOneWidget);
    expect(find.text('Test'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Confidence'), 200);
    expect(find.text('93%'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('66%'), findsOneWidget);
  });

  testWidgets('marks missing fields and expired cards', (tester) async {
    await open(
      tester,
      ScannedCard(
        number: CardNumber('4242424242424242'),
        layout: CardNumberLayout.row,
        numberConfidence: 1,
        expiry: CardExpiry(1, 2020),
        expiryConfidence: 1,
      ),
    );
    expect(find.text('NAME NOT READ'), findsOneWidget);
    expect(find.text('Expired'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('not read'), 200);
    expect(find.text('not read'), findsOneWidget);
  });

  testWidgets('closes with the chosen action', (tester) async {
    final actions = await open(tester, card);
    await tester.scrollUntilVisible(find.text('Scan another card'), 200);
    await tester.tap(find.text('Scan another card'));
    await tester.pumpAndSettle();
    expect(actions, [ResultAction.scanAgain]);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(actions, [ResultAction.scanAgain, ResultAction.done]);
  });
}
