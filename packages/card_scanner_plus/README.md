# card_scanner_plus

The package your app depends on. It provides the public API, the scanner
controller and the default UI, and endorses the iOS and Android
implementations.

> Status: milestone 4. The full API below is implemented and tested. iOS is
> verified on an iPhone; Android arrives in milestone 5.

Setup steps (Info.plist, Podfile) are in the [root README](../../README.md).

## 1. Ready-made scanner

```dart
switch (await CardScanner.scan(context)) {
  case CardScanSuccess(:final card):
    print(card.number.masked);   // •••• •••• •••• 4242
    print(card.expiry);          // 08/29
    print(card.holderName);      // JANE DOE
    print(card.brand);           // CardBrand.mada
    print(card.layout);          // CardNumberLayout.column
  case CardScanCancelled():
    break;
  case CardScanFailure(:final error):
    print(error);                // permissionDenied, timeout, …
}
```

The page shows the camera with a card frame, a hint, a chip per field, and
close, card-orientation and torch buttons. It returns:

| Outcome | When |
|---|---|
| `CardScanSuccess(card)` | A card was read (after a short confirmation, 400 ms) |
| `CardScanCancelled()` | The user closed the page or went back while scanning |
| `CardScanFailure(error)` | The user closed the page while it showed a failure, such as missing camera permission; or the timeout elapsed |

Missing permission, a busy camera and an expired card are explained on the
page with an action (allow, open Settings, try again, scan another card). When
the user returns from Settings with access allowed, scanning starts on its own.

You can also push `CardScannerPage.route()` yourself.

## 2. The scanner inside your own screen

```dart
class _PayScreenState extends State<PayScreen> {
  final _controller = CardScannerController(
    options: const CardScanOptions(requiredFields: {CardField.number, CardField.expiry}),
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (_controller.value case CardScanCompleted(:final card)) {
        // Use the card; call _controller.reset() to scan another.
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
        Positioned.fromRect(rect: cardRect, child: const MyCardHint()),
      ],
    ),
  );
}
```

`CardScannerView` covers its space with the camera image, starts an idle
controller when it appears, tells the controller where the card frame is (text
is only read there), and announces confirmed fields to screen readers.

### Controller

| Member | What it does |
|---|---|
| `value` | The current `CardScanState`; the controller is a `ValueListenable` |
| `start()` | Checks or asks for camera permission, starts the camera and scans. Restarts when running |
| `pause()` / `resume()` | Stops and resumes reading frames; the preview keeps running |
| `reset()` | Forgets the votes and scans again on the running camera, for example after a result |
| `stop()` | Stops the camera; back to `CardScanIdle` |
| `setTorch(bool)` / `toggleTorch()`, `hasTorch`, `isTorchOn` | Torch |
| `options` | Read or replace the `CardScanOptions` while scanning |
| `openAppSettings()` | Opens the app's page in Settings |
| `dispose()` | Stops the camera and releases everything |

### States

```text
CardScanIdle → CardScanRequestingPermission → CardScanStarting → CardScanScanning ⇄ CardScanPaused
                                                                       ↓
                                                     CardScanCompleted | CardScanFailed
```

- `CardScanScanning` has the `preview`, the voting `progress`, the latest
  frame (`lastStep`, for debug overlays) and `interrupted`.
- `CardScanCompleted` and `CardScanFailed` keep the camera running when the
  scan itself ended (a card, a timeout, an expired card), so `reset()` is
  instant. When the camera or permission failed, `preview` is null and
  `start()` tries again.

### Errors

`CardScanError` is sealed: `CardScanPermissionDenied(permanently)`,
`CardScanPermissionRestricted`, `CardScanCameraUnavailable`,
`CardScanTimeout(after)`, `CardScanCardExpired(card)`, `CardScanNotFound(missing)`
(photos), `CardScanInvalidImage` (photos), `CardScanUnsupported` and
`CardScanUnknownError`.

## 3. No UI

```dart
final outcome = await CardScanner.scanImage(jpegBytes);    // a photo
final result = const CardTextParser().parse(ocrLines);      // your own OCR
```

## Options

| Option | Default | Meaning |
|---|---|---|
| `requiredFields` | `{number}` | Fields that must be read. The number is always required |
| `optionalFields` | `{expiry, holderName}` | Fields worth waiting `gracePeriod` for |
| `gracePeriod` | 1.5 s | How long to wait for optional fields after the required ones |
| `policy` | — | A custom `ScanPolicy` that decides when the scan is complete |
| `validation` | `strict` | `strict`: Luhn plus network lengths. `lenient`: no Luhn, exact grouping, 5 agreeing frames |
| `brands` | standard | A `CardBrandRegistry`, to add or remove networks |
| `thresholds` | 3 / 3 / 5 | Agreeing frames that confirm the number, expiry and name |
| `timeout` | none | Fail with `CardScanTimeout` after scanning this long |
| `acceptExpired` | `true` | When false, an expired card fails with `CardScanCardExpired` |
| `cardOrientation` | `landscape` | The card frame's initial orientation; `portrait` for vertical cards |
| `restrictToGuide` | `true` | Read text only in and around the card frame |
| `haptics` | `true` | Vibrate briefly on success |
| `secureScreen` | `false` | Block screenshots while scanning (Android) |
| `resolution`, `recognitionMode`, `maxFramesPerSecond` | 1080p, accurate, 10 | Camera and recognition settings |

## Styling and text

`CardScannerTheme` is a `ThemeExtension`. Set any of its colours, the frame's
radius and stroke, or the hint style, in your app theme or per scanner:

```dart
ThemeData(extensions: const [
  CardScannerTheme(guideLockedColor: Colors.amber, guideRadius: 8),
]);
```

`CardScannerStrings` holds every visible and announced string, in English by
default. Pass a translated copy to `CardScanner.scan`, `CardScannerPage`,
`CardScannerView` or `CardScannerOverlay`.

The UI works right to left. Digits and dates always read left to right.

## Tests

```sh
flutter test                                        # unit, widget and golden tests
flutter test --update-goldens test/goldens_test.dart  # after an intended UI change
```

Widget tests use `FakeCardScannerPlatform` from
`package:card_scanner_plus_platform_interface/testing.dart`:

```dart
final fake = FakeCardScannerPlatform();
CardScannerPlatform.instance = fake;
// … pump a CardScannerView, then:
fake.emitLines([RecognizedTextLine('4242 4242 4242 4242', box)]);
```

## License

MIT. See [LICENSE](../../LICENSE).
