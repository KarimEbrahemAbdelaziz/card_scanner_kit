# card_scanner_plus example

Showcase and device-testing app for `card_scanner_plus`.

> Status: milestone 5. The library's full-screen scanner, and a live scanner
> with debug tools built on `CardScannerController` and `CardScannerView`, on
> iOS and Android. The full showcase arrives in milestone 6.

## Run on an iPhone

```sh
cd example
flutter run --release -d <your iPhone>   # or open ios/Runner.xcworkspace in Xcode
```

The project uses automatic signing. If Xcode asks, choose your team under
**Runner → Signing & Capabilities**. The first launch asks for camera access.

## Scan a card

**Scan a card** opens `CardScanner.scan`, the library's own page, exactly as
an app gets it. Fit the card inside the frame: each field's chip turns green
once enough frames agree (number 3, expiry 3, name 5), the frame turns green
when the number is confirmed, and the page closes with the card. The result
sheet masks the number unless you choose to reveal it.

## Live scan with debug tools

Integration level 2: a `CardScannerView` whose custom overlay draws the
library's `CardScannerOverlay` plus debug boxes, with a bottom panel showing
the votes, timings and switches. The debug overlays are off until you switch
them on.

| Control | What it does |
|---|---|
| Torch (top right) | Turns the torch on or off |
| **Fields** | Highlights what the parser picked in the latest frame: cyan for the number groups, amber for the expiry, violet for the name |
| **Lines** | Outlines every line Vision recognized |
| **Text** | Prints the recognized text above each line, to see misreads such as `14464` for a boxed `4464` |
| **Digits** | Shows the number unmasked while scanning |
| **Portrait card** | Switches the guide to a vertical card (`CardScanOptions.cardOrientation`) |
| **Full frame** | Recognizes text in the whole image instead of the guide (`restrictToGuide: false`) |
| **Lenient** | Accepts numbers that fail the Luhn check but have an exact grouping, 5 agreeing frames (`validation`) |
| **Reset** | Forgets the votes so far (`controller.reset()`) |

The footer shows frames per second, recognition time per frame and the line
count.

Card data is never saved or logged.

## Run on Android

```sh
cd example
flutter run -d emulator-5554     # or a phone; Android 7.0+
```

The emulator's back camera shows a virtual room, so live scanning can't read
a card there; scan photos instead (see below), or use a phone.

## Tests

```sh
flutter test   # widget tests drive both flows with FakeCardScannerPlatform
```

Integration tests run the real plugin on a device, emulator or simulator:

| Test | What it checks |
|---|---|
| `integration_test/photo_scan_test.dart` | Generated card photos (row, boxed column, 2×2, Amex) are read through ML Kit or Vision; a photo without a card and bytes that aren't an image fail correctly |
| `integration_test/camera_session_test.dart` | A live session starts, frames arrive upright at most 10 per second, pause and resume work, and it stops. Skips without camera access |

```sh
flutter test integration_test/photo_scan_test.dart -d <device>
```

For the camera test, grant camera access between an install and the run (see
the [Android package README](../packages/card_scanner_plus_android/README.md#tests)).

## Planned screens (milestone 6)

| Screen | Purpose |
|---|---|
| Home | Card illustration; actions for scanning, scanning from a photo, the custom UI demo and the debug scanner |
| Custom scanner demo | `CardScannerView` with an app-defined overlay |
| Debug scanner | Grows out of the live scan page: group links, the layout found and votes per field |
| Result | The scan rendered as a card: masked number with a reveal toggle, expiry, name, brand, layout and confidence |
| Settings | Required fields, strict or lenient checking, timeout, haptics, torch, frame orientation |
