import 'package:card_scanner_plus_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('example app boots to its home screen', (tester) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.text('Card Scanner Plus'), findsOneWidget);
    expect(find.text('Scan a card'), findsOneWidget);
  });
}
