# card_scanner_plus

On-device payment card scanning for Flutter. Point the camera at a card and
get back its **number**, **expiry date**, **cardholder name** and **brand**,
with no network access.

> **Version 0.1.0** (local release, 2026-12-01). Verified on an iPhone with
> real cards in both number layouts, and on the Android emulator with photos
> and the live camera pipeline, in debug and release builds. Android phones
> are still to be tested. See [docs/ACCEPTANCE.md](docs/ACCEPTANCE.md).

## Highlights

- **Card number layouts:**
  - Single row: `#### #### #### ####`
  - Single column: four stacked groups, often boxed (common on the back of Mada cards)
  - 2×2: two rows of two groups
- **Accurate by design:**
  - Luhn check and brand-length rules.
  - Fields are confirmed across several camera frames, not trusted from a single frame.
  - Common OCR misreads are repaired.
- **Built-in brands:** Visa, Mastercard, Amex, Discover, JCB, Diners, UnionPay,
  Maestro and **Mada**. You can add other networks through `CardBrandRegistry`.
- **Private:** everything runs on the device. No frames are stored, the CVV is
  never read, and the number is masked in logs.
- **Three integration levels:** a ready-made full-screen scanner, an embeddable
  view with a custom overlay, or headless still-image scanning.

## Requirements

| | Minimum |
|---|---|
| Flutter | 3.44.7 (Dart 3.12.2), pinned in [`.fvmrc`](.fvmrc) |
| iOS | **15.1** |
| Android | 7.0 (API 24), compiled against API 36 |
| Xcode | 27.x (see the [Xcode 27 note](#xcode-27-and-ios-deployment-targets)) |

## Integration

> Everything below works on iOS and Android. Android has so far been tested
> on the emulator; testing on a phone is still to come.

**1. Add the dependency.** The package isn't published. Reference it by path or
by your local git URL:

```yaml
dependencies:
  card_scanner_plus:
    path: ../card_scanner_plus/packages/card_scanner_plus
```

**2. iOS:** add a camera usage description to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>The camera is used to scan payment cards on your device.</string>
```

**3. Android:** nothing to add. The plugin declares the `CAMERA` permission.

**4. Scan:**

```dart
final outcome = await CardScanner.scan(context);
switch (outcome) {
  case CardScanSuccess(:final card):
    print(card.number.masked);   // •••• •••• •••• 4242
    print(card.expiry);          // 08/29
    print(card.holderName);      // JANE DOE
    print(card.brand);           // CardBrand.mada
  case CardScanCancelled():
    break;
  case CardScanFailure(:final error):
    print(error);                // permissionDenied, cameraUnavailable, timeout, …
}
```

Pass `CardScanOptions` to require fields, set a timeout, reject expired cards
or switch to lenient validation. Style the UI with the `CardScannerTheme` theme
extension and translate it with `CardScannerStrings`.

For your own screen around the scanner, use `CardScannerView` with a
`CardScannerController`. For photos, use `CardScanner.scanImage(bytes)`. The
[package README](packages/card_scanner_plus/README.md) documents all three
levels.

### Xcode 27 and iOS deployment targets

Xcode 27 rejects deployment targets below iOS 15. Flutter 3.44's generated
`Flutter.podspec` still declares 13.0, so add this to your app's
`ios/Podfile` (the example app already has it):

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

## Architecture

A federated plugin in one Dart [pub workspace](https://dart.dev/tools/pub/workspaces):

```
                 your app
                    │
           card_scanner_plus              public API, controller, widgets
             │                    │
card_scanner_plus_core   card_scanner_plus_platform_interface
  (pure Dart parsing)     (native contract, plain channels)
                            ▲                  ▲
           card_scanner_plus_ios      card_scanner_plus_android
           AVFoundation + Vision      CameraX + ML Kit
```

| Package | Role |
|---|---|
| [`card_scanner_plus`](packages/card_scanner_plus) | The only package apps depend on |
| [`card_scanner_plus_core`](packages/card_scanner_plus_core) | Pure-Dart parsing: number layouts, Luhn, brands, expiry, name, voting across frames |
| [`card_scanner_plus_platform_interface`](packages/card_scanner_plus_platform_interface) | The abstract native contract |
| [`card_scanner_plus_ios`](packages/card_scanner_plus_ios) | iOS 15.1+ camera and text recognition |
| [`card_scanner_plus_android`](packages/card_scanner_plus_android) | Android 7.0+ camera and text recognition |
| [`example`](example) | Showcase and device-testing app |

**Native code only runs the camera and reads text.** It sends text lines with
their positions to Dart, and all card logic lives once in
`card_scanner_plus_core`. So iOS and Android behave the same, and the parser is
tested in milliseconds without a device.

Full design: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Development

```sh
flutter pub get          # resolves the whole workspace (one pubspec.lock)
tool/check.sh                         # toolchain, iOS target, format, analyze, tests, iOS + Android builds
tool/check.sh --no-build              # same, without the native builds
tool/check.sh --ios-tests             # also runs the native XCTests on an iPhone simulator
tool/check.sh --android-tests         # also runs the Kotlin unit tests
tool/check.sh --integration <device>  # also scans sample card photos on a device or emulator
```

Run the example on a device:

```sh
cd example && flutter run --release   # the showcase app: every screen and sample cards
```

> **Keep the repo out of iCloud-synced folders** such as `~/Desktop` or
> `~/Documents` when Desktop & Documents sync is on. iCloud adds extended
> attributes while Xcode signs `Flutter.framework`, and the iOS build fails with
> *"resource fork, Finder information, or similar detritus not allowed"*.
> `tool/check.sh` warns about this.

Commits follow [Conventional Commits](https://www.conventionalcommits.org/)
with a package scope, for example `feat(core): …`, `fix(ios): …` or
`docs: …`.

## Roadmap

- [x] **0. Scaffold:** workspace, code checks, license, READMEs, check script, example shell
- [x] **1. Core:** parsers, number layouts, box-border cleanup, expiry labels, names, Mada table, voting
- [x] **2. Platform interface:** channel protocol, message types and a fake native layer for tests
- [x] **3. iOS:** AVFoundation camera, Flutter texture, Vision recognition, live scan page in the example (verified on an iPhone)
- [x] **4. App-facing API:** controller, view, full-screen page, theme, strings, golden tests
- [x] **5. Android:** CameraX, Flutter texture, ML Kit recognition (verified on the emulator)
- [x] **6. Example app:** full showcase UI, custom and debug scanners, photo scanning, sample cards, settings
- [x] **7. Hardening:** Android close-focus zoom and frame reuse, R8 rules for release builds, docs, acceptance checks, `v0.1.0`

## Limitations

- **No CVV:** it is never read, by design.
- **Latin names only** in v1.
- **Upright cards only:** text must be roughly upright relative to the camera.
  Vertical cards are supported through a portrait guide frame.
- **Not PCI-certified:** don't store full card numbers.
- **Android app size:** ML Kit's bundled recognizer adds about 11 MB per CPU
  architecture. Ship an App Bundle so each device gets only its own.
- **Android phones untested so far:** Android is verified on the emulator;
  the emulator's camera can't show a card, so live card reading on Android
  still needs a phone.

## License

[MIT](LICENSE) © 2026 Karim Ebrahem
