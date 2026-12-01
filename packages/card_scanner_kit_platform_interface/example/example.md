# Example

This package is part of
[card_scanner_kit](https://pub.dev/packages/card_scanner_kit). Apps don't use
it directly: depend on `card_scanner_kit` and it is included automatically.

```dart
import 'package:card_scanner_kit/card_scanner_kit.dart';

final outcome = await CardScanner.scan(context);
```

See the [example app](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/example)
for every feature.

## Testing with the fake platform

```dart
import 'package:card_scanner_kit_platform_interface/testing.dart';

final fake = FakeCardScannerPlatform();
CardScannerPlatform.instance = fake;
// … start scanning through card_scanner_kit, then:
fake.emitLines([RecognizedTextLine('4242 4242 4242 4242', NormalizedBox.full)]);
```
