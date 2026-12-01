# card_scanner_plus example

The showcase and device-testing app for `card_scanner_plus`. It uses every
integration level of the library, on iOS and Android, in light and dark mode.

## Screens

| Screen | What it shows |
|---|---|
| **Home** | Opens the library's ready-made scanner and the other screens |
| **Scan a card** | Level 1: `CardScanner.scan`, exactly as an app gets it, with the options from Settings |
| **Result** | The scan drawn as a card in its network's colours, masked until you choose "Show full number"; network, layout, expiry, name, Luhn check, and confidence per field |
| **Scan a photo** | Level 3: `CardScanner.scanImage` on a photo from your library or the camera app, or on one of four built-in sample cards |
| **Custom scanner** | Level 2: a `CardScannerController` and `CardScannerView` with the app's own overlay (a frame that fills as fields are confirmed, and a checklist). Failures fall back to the library's `CardScannerOverlay` |
| **Debug scanner** | Level 2 for tuning: recognized text boxes, the parser's fields with the number's groups linked in reading order and the layout found, votes per field, frames per second and recognition time |
| **Settings** | Required fields, strict or lenient checking, time limit, expired cards, card frame orientation, recognition region, resolution, haptics, theme, and a branded `CardScannerTheme` |

Settings live in memory and reset when the app restarts. Card data is never
saved, logged or sent.

## Sample cards

The photo screen draws four made-up cards in code (`lib/photo/`), one per
number layout:

| Card | Layout | Number |
|---|---|---|
| Classic | Single row | 4242 4242 4242 4242 (Visa test number) |
| Mada back | Boxed single column | 5081 6000 2468 0132 (invented, on a Mada prefix) |
| Platinum | 2 × 2 | 5555 5555 5555 4444 (Mastercard test number) |
| Gold | Single row, 4-6-5 | 3782 822463 10005 (Amex test number) |

They make photo scanning work on simulators and emulators, which have no card
to point the camera at. The integration tests check that each one is read on
both platforms.

## Run

```sh
cd example
flutter run -d <iPhone>          # iOS 15.1+; choose your team in Xcode if asked
flutter run -d emulator-5554     # Android 7.0+
```

The emulator's back camera shows a virtual room, so live scanning can't read a
card there; use **Scan a photo** with the sample cards, or a phone.

## Tests

```sh
flutter test   # widget tests for every screen, driven by FakeCardScannerPlatform
flutter test --update-goldens test/goldens_test.dart   # after an intended UI change
```

`test/goldens` holds a golden image of every screen in light and dark mode.

Integration tests run the real plugin on a device, emulator or simulator:

| Test | What it checks |
|---|---|
| `integration_test/photo_scan_test.dart` | Generated card photos and all four sample cards are read through ML Kit or Vision; a photo without a card and bytes that aren't an image fail correctly |
| `integration_test/camera_session_test.dart` | A live session starts, frames arrive upright at most 10 per second, pause and resume work, and it stops. Skips without camera access |

```sh
flutter test integration_test/photo_scan_test.dart -d <device>
```

For the camera test, grant camera access between an install and the run (see
the [Android package README](../packages/card_scanner_plus_android/README.md#tests)).

## Structure

```
lib/
  app/       ExampleApp, themes, settings and their scope
  home/      home screen
  result/    result screen and the card drawing
  photo/     photo scanning, picker and sample cards
  custom/    custom scanner and its overlay
  debug/     debug scanner, overlay painter and panel
  settings/  settings screen
```
