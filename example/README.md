# card_scanner_plus example

Showcase and device-testing app for `card_scanner_plus`.

> Status: milestone 3. A live scanner with debug overlays, built directly on
> the platform interface and `ScanSession`. The full showcase arrives in
> milestone 6.

## Run on an iPhone

```sh
cd example
flutter run --release -d <your iPhone>   # or open ios/Runner.xcworkspace in Xcode
```

The project uses automatic signing. If Xcode asks, choose your team under
**Runner → Signing & Capabilities**. The first launch asks for camera access.

## Live scan

Tap **Scan a card** and fit the card inside the frame. Each field locks once
enough frames agree (number 3, expiry 3, name 5), then the result sheet shows
the card. The number is masked unless you choose to reveal it.

Scanning shows only the camera and the card guide. The debug overlays below
are off until you switch them on in the bottom panel.

| Control | What it does |
|---|---|
| Torch (top right) | Turns the torch on or off |
| **Fields** | Highlights what the parser picked in the latest frame: cyan for the number groups, amber for the expiry, violet for the name |
| **Lines** | Outlines every line Vision recognized |
| **Text** | Prints the recognized text above each line, to see misreads such as `14464` for a boxed `4464` |
| **Digits** | Shows the number unmasked while scanning |
| **Portrait card** | Switches the guide to a vertical card |
| **Full frame** | Recognizes text in the whole image instead of the guide |
| **Lenient** | Accepts numbers that fail the Luhn check but have an exact grouping (5 agreeing frames) |
| **Reset** | Forgets the votes so far |

The footer shows frames per second, recognition time per frame and the line
count.

Card data is never saved or logged.

## Tests

```sh
flutter test   # widget tests drive the page with FakeCardScannerPlatform
```

## Planned screens (milestone 6)

| Screen | Purpose |
|---|---|
| Home | Card illustration; actions for scanning, scanning from a photo, the custom UI demo and the debug scanner |
| Default scanner | The library's own page, exactly as an app gets it |
| Custom scanner demo | `CardScannerView` with an app-defined overlay |
| Debug scanner | Grows out of the live scan page: group links, the layout found and votes per field |
| Result | The scan rendered as a card: masked number with a reveal toggle, expiry, name, brand, layout and confidence |
| Settings | Required fields, strict or lenient checking, timeout, haptics, torch, frame orientation |
