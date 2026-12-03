# Examples

The full showcase app (ready-made scanner, custom overlay, debug scanner,
photos and sample cards, settings) is in the repository's
[example](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/example)
folder.

## The ready-made scanner

```dart
import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

class CheckoutButton extends StatelessWidget {
  const CheckoutButton({super.key});

  Future<void> _scan(BuildContext context) async {
    final outcome = await CardScanner.scan(context);
    if (!context.mounted) return;
    final message = switch (outcome) {
      CardScanSuccess(:final card) => 'Card ${card.number.masked}',
      CardScanCancelled() => 'Cancelled',
      CardScanFailure(:final error) => 'Failed: $error',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: () => _scan(context),
    child: const Text('Scan card'),
  );
}
```

## Inside your own screen

```dart
class PayScreen extends StatefulWidget {
  const PayScreen({super.key});

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  final _controller = CardScannerController(
    options: const CardScanOptions(
      requiredFields: {CardField.number, CardField.expiry},
    ),
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (_controller.value case CardScanCompleted(:final card)) {
        Navigator.of(context).pop(card);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CardScannerView(controller: _controller),
  );
}
```

## A photo

```dart
final outcome = await CardScanner.scanImage(jpegBytes);
```
