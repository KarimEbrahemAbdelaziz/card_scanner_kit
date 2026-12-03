<p align="center">
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/logo.svg" width="96" alt="Card Scanner Kit logo">
</p>

<h1 align="center">Card Scanner Kit</h1>

<p align="center">
  On-device payment card scanning for Flutter.<br>
  Point the camera at a card and get its <b>number</b>, <b>expiry date</b>, <b>cardholder name</b> and <b>brand</b>, with no network access.
</p>

<p align="center">
  <a href="https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/actions/workflows/ci.yml"><img src="https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://pub.dev/packages/card_scanner_kit"><img src="https://img.shields.io/pub/v/card_scanner_kit.svg" alt="pub package"></a>
  <img src="https://img.shields.io/badge/platform-iOS%2015.1%2B%20%7C%20Android%207.0%2B-4F46E5" alt="Platforms: iOS 15.1+ and Android 7.0+">
  <img src="https://img.shields.io/badge/Flutter-%E2%89%A53.44-02569B?logo=flutter" alt="Flutter 3.44 or newer">
  <a href="https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-green.svg" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://karimebrahemabdelaziz.github.io/card_scanner_kit/"><b>Documentation</b></a> ·
  <a href="https://karimebrahemabdelaziz.github.io/card_scanner_kit/docs.html#quick-start">Quick start</a> ·
  <a href="https://karimebrahemabdelaziz.github.io/card_scanner_kit/api/">API reference</a> ·
  <a href="https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/example">Example app</a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/home.png" width="200" alt="Example app home screen">&nbsp;
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/scanner.png" width="200" alt="The ready-made scanner reading a card with a 4-row number">&nbsp;
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/result.png" width="200" alt="A scanned card">&nbsp;
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/custom.png" width="200" alt="A custom scanner overlay">
</p>

## Features

- **Every common number layout.** One row (`#### #### #### ####`), a single
  column of four stacked groups (often boxed, as on the back of Mada cards),
  and 2 × 2. Amex 4-6-5 and Diners 4-6-4 groupings too.
- **Accurate by design.** The Luhn check and each network's lengths; fields
  confirmed across several camera frames instead of trusting one; common OCR
  misreads repaired (`O`→`0`, `S`→`5`, …); card box borders, phone numbers and
  the CVV ignored.
- **Nine networks built in:** Visa, Mastercard, American Express, Discover,
  JCB, Diners Club, UnionPay, Maestro and **Mada** (97 BINs, preferred on
  co-badged cards). Add your own with `CardBrandRegistry`.
- **Private.** Everything runs on the device with Apple Vision and Google ML
  Kit's bundled model. No frames are stored, the CVV is never read, and card
  numbers are masked in `toString()`.
- **Three ways to integrate:** a ready-made full-screen scanner, an embeddable
  view with your own overlay, or headless scanning of photos.
- **Polished default UI.** Animated card frame, live field chips, torch and
  vertical-card toggles, clear permission and error states, light and dark,
  right to left, screen-reader announcements, all themeable and translatable.
- **Fast.** Text is read only inside the card frame, at up to 10 frames per
  second; parsing a frame takes well under a millisecond.

## Installation

```sh
flutter pub add card_scanner_kit
```


### iOS

Add a camera usage description to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>The camera is used to scan payment cards on your device.</string>
```

The minimum deployment target is iOS 15.1. With Xcode 27, which rejects pods
that target iOS 13, see [Xcode 27](#xcode-27).

### Android

Nothing to add: the plugin declares the `CAMERA` permission and ships the R8
rules that release builds need. Android 7.0 (API 24) or newer.

ML Kit's bundled recognizer adds about 11 MB per CPU architecture, so publish
an App Bundle (`flutter build appbundle`) and each device downloads only its
own.

## Usage

### 1. The ready-made scanner

```dart
import 'package:card_scanner_kit/card_scanner_kit.dart';

final outcome = await CardScanner.scan(context);
switch (outcome) {
  case CardScanSuccess(:final card):
    print(card.number.masked);   // •••• •••• •••• 4242
    print(card.expiry);          // 08/29
    print(card.holderName);      // JANE DOE
    print(card.brand);           // CardBrand.visa
    print(card.layout);          // CardNumberLayout.row
  case CardScanCancelled():
    break;
  case CardScanFailure(:final error):
    print(error);                // permissionDenied, timeout, …
}
```

The page asks for camera permission, explains a denial (and resumes after the
user allows access in Settings), shows live progress, and closes with the card.

### 2. The scanner inside your own screen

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
        // Use the card. Call _controller.reset() to scan another.
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose(); // stops the camera
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CardScannerView(
    controller: _controller,
    // Optional: replace or extend the default overlay.
    overlayBuilder: (context, state, cardRect) => Stack(
      children: [
        CardScannerOverlay(controller: _controller, cardRect: cardRect),
        const Positioned(top: 48, left: 16, child: Text('Scan to pay')),
      ],
    ),
  );
}
```

### 3. Photos, without UI

```dart
final outcome = await CardScanner.scanImage(jpegBytes);
```

Or parse text from your own recognizer with
`const CardTextParser().parse(lines)`.

## Options

```dart
const options = CardScanOptions(
  requiredFields: {CardField.number, CardField.expiry},
  timeout: Duration(seconds: 30),
  acceptExpired: false,
  validation: CardValidation.strict,
);
final outcome = await CardScanner.scan(context, options: options);
```

| Option | Default | What it does |
|---|---|---|
| `requiredFields` | `{number}` | Fields that must be read. The number is always required |
| `optionalFields` | `{expiry, holderName}` | Fields worth waiting `gracePeriod` (1.5 s) for |
| `validation` | `strict` | `strict`: Luhn and network lengths. `lenient`: no Luhn, exact grouping, more agreeing frames |
| `timeout` | none | Fail with `CardScanTimeout` after scanning this long |
| `acceptExpired` | `true` | When `false`, an expired card fails with `CardScanCardExpired` |
| `cardOrientation` | `landscape` | `portrait` for vertical cards |
| `brands` | standard | A `CardBrandRegistry` to add or remove networks |
| `policy` | — | A custom `ScanPolicy` deciding when the scan is complete |
| `restrictToGuide`, `resolution`, `maxFramesPerSecond`, `haptics`, `secureScreen` | | Camera and behaviour settings |

## Theming and text

```dart
MaterialApp(
  theme: ThemeData(
    extensions: const [
      CardScannerTheme(guideLockedColor: Colors.amber, guideRadius: 8),
    ],
  ),
);

CardScanner.scan(
  context,
  strings: const CardScannerStrings(title: 'Escanear tarjeta'),
);
```

`CardScannerTheme` is a `ThemeExtension` from
[`material_ui`](https://pub.dev/packages/material_ui) with 13 values;
`CardScannerStrings` holds every visible and announced string (English by
default). An app still on `package:flutter/material.dart` can't put the theme
in its `ThemeData`, so it passes it to `CardScanner.scan` or `CardScannerView`
with `theme:` instead.

## Example app

The [example](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/example) shows every integration level: the ready-made scanner,
a custom overlay, a debug scanner with text boxes and votes, photo scanning
with four built-in sample cards, and settings for every option.

<p align="center">
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/photo.png" width="200" alt="Scanning a photo or a sample card">&nbsp;
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/debug.png" width="200" alt="The debug scanner">&nbsp;
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/settings.png" width="200" alt="Settings">&nbsp;
  <img src="https://raw.githubusercontent.com/KarimEbrahemAbdelaziz/card_scanner_kit/main/website/assets/screenshots/dark.png" width="200" alt="Dark mode">
</p>

```sh
cd example && flutter run
```

## How it works

```
                 your app
                    │
           card_scanner_kit               CardScanner, controller, widgets
             │                 │
card_scanner_kit_core   card_scanner_kit_platform_interface
  pure-Dart parsing        native contract (plain channels)
                             ▲                  ▲
          card_scanner_kit_ios      card_scanner_kit_android
          AVFoundation + Vision      CameraX + ML Kit
```

Native code only runs the camera and reads text. It sends lines of text with
their positions to Dart, where `card_scanner_kit_core` finds the number's
groups by geometry, validates them, reads the expiry and the name, and votes
across frames until each field is confirmed. iOS and Android therefore behave
the same, and the parsing is tested in milliseconds without a device.

| Package | Role |
|---|---|
| [`card_scanner_kit`](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/packages/card_scanner_kit) | The package apps depend on |
| [`card_scanner_kit_core`](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/packages/card_scanner_kit_core) | Pure-Dart parsing, usable without Flutter |
| [`card_scanner_kit_platform_interface`](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/packages/card_scanner_kit_platform_interface) | The native contract and a fake platform for tests |
| [`card_scanner_kit_ios`](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/packages/card_scanner_kit_ios) | iOS 15.1+: AVFoundation and Vision |
| [`card_scanner_kit_android`](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/tree/main/packages/card_scanner_kit_android) | Android 7.0+: CameraX and ML Kit |

More in the [documentation](https://karimebrahemabdelaziz.github.io/card_scanner_kit/docs.html)
and [docs/ARCHITECTURE.md](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/blob/main/docs/ARCHITECTURE.md).

## Testing your app

Swap in the fake platform and feed it recognized text:

```dart
import 'package:card_scanner_kit_platform_interface/testing.dart';

final fake = FakeCardScannerPlatform();
CardScannerPlatform.instance = fake;
// … pump a CardScannerView, then:
fake.emitLines([RecognizedTextLine('4242 4242 4242 4242', box)]);
```

## Privacy

- Recognition runs on the device; the library makes no network requests.
- Camera frames never leave native code and are never written to disk; only
  text and positions reach Dart.
- The CVV is never read. `CardNumber` and `ScannedCard` mask the number in
  `toString()`, and nothing is logged.
- Android can block screenshots while scanning (`secureScreen: true`).
- The library isn't PCI-certified. Don't store full card numbers.

## Xcode 27

Xcode 27 rejects deployment targets below iOS 15, while Flutter's generated
`Flutter.podspec` still declares 13.0. Raise every pod in your `ios/Podfile`:

```ruby
IOS_DEPLOYMENT_TARGET = '15.1'
platform :ios, IOS_DEPLOYMENT_TARGET

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      current = config.build_settings['IPHONEOS_DEPLOYMENT_TARGET']
      next if current.nil? || Gem::Version.new(current) >= Gem::Version.new(IOS_DEPLOYMENT_TARGET)

      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = IOS_DEPLOYMENT_TARGET
    end
  end
end
```

## Limitations

- The CVV is never read, by design.
- Cardholder names are read in Latin script.
- Text must be roughly upright to the camera; vertical cards use the portrait
  frame.
- Web and desktop aren't supported.

## Contributing

Issues and pull requests are welcome; see [CONTRIBUTING.md](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/blob/main/CONTRIBUTING.md).
The whole workspace is checked with one script:

```sh
flutter pub get
tool/check.sh                # format, analyze, tests, iOS and Android builds
tool/check.sh --no-build     # without the builds
```

## License

[MIT](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/blob/main/LICENSE) © 2026 Karim Ebrahem
