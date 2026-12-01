# card_scanner_plus

The package your app depends on. It provides the public API, the scanner
controller and the default UI, and endorses the iOS and Android
implementations.

> Status: scaffold only (milestone 0). The public API lands in milestone 4.
> The sketch below is the approved design and may change in small details.

## Integration levels

```dart
// 1. Ready-made full-screen scanner
final outcome = await CardScanner.scan(context, options: CardScanOptions.standard);
switch (outcome) {
  case CardScanSuccess(:final card):  // card.number, card.expiry, card.holderName, card.brand, card.layout
  case CardScanCancelled():
  case CardScanFailure(:final error): // permissionDenied | cameraUnavailable | timeout | …
}

// 2. The scanner inside your own screen
final controller = CardScannerController(options: CardScanOptions.standard);
CardScannerView(controller: controller, overlayBuilder: (context, state, cardRect) => …);

// 3. No UI
final outcome = await CardScanner.scanImage(bytes);
```

See the [root README](../../README.md) for setup steps and
[docs/ARCHITECTURE.md](../../docs/ARCHITECTURE.md) for the full design.

## License

MIT. See [LICENSE](../../LICENSE).
