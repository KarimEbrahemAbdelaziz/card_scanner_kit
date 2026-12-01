# card_scanner_plus example

Showcase and device-testing app for `card_scanner_plus`.

> Status: placeholder (milestone 0). It proves the federated plugin builds and
> links on iOS 15.1+ and Android 7.0+. The full app arrives in milestone 6.

## Run

```sh
cd example
flutter run            # pick your iPhone or the Android emulator
```

On iOS, open `ios/Runner.xcworkspace` once in Xcode and choose your signing
team under **Runner → Signing & Capabilities** before running on a device.

## Planned screens (milestone 6)

| Screen | Purpose |
|---|---|
| Home | Card illustration; actions for scanning, scanning from a photo, the custom UI demo and the debug scanner |
| Default scanner | The library's own page, exactly as an app gets it |
| Custom scanner demo | `CardScannerView` with an app-defined overlay |
| Debug scanner | Live text boxes, detected digit groups and their links, the layout found, frames per second, recognition time and votes per field |
| Result | The scan rendered as a card: masked number with a reveal toggle, expiry, name, brand, layout and confidence |
| Settings | Required fields, strict or lenient checking, timeout, haptics, torch, frame orientation |

Card data is never saved.
