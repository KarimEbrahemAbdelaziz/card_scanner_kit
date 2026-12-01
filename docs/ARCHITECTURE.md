# Architecture

This is the approved design for `card_scanner_plus`. It is the reference for
every milestone, so keep it updated when a decision changes.

## 1. Goals and constraints

| | Decision |
|---|---|
| Fields | Card number, expiry date, cardholder name, brand. **The CVV is never read.** |
| Number layouts | Single row, single column (four stacked groups, often boxed), 2×2 |
| Platforms | iOS **15.1+** and Android 7.0+ (API 24) in v1 |
| Toolchain | Flutter 3.44.7 / Dart 3.12.2 (pinned in `.fvmrc`); Xcode 27 |
| Names | Latin script only in v1 |
| Distribution | Local git repo only, never published; MIT license |
| Layout | Federated plugin, several packages in one pub workspace |
| Privacy | On-device only: no network, no stored frames, number masked in logs |
| iOS 15 verification | Enforced at build time (deployment target plus `#available`). Device testing runs on newer iOS |

Out of scope for v1: CVV, web and desktop, NFC, non-Latin names, server calls,
text rotated 90° relative to the camera.

## 2. Packages and dependency direction

```
                 app
                  │
         card_scanner_plus                  presentation → application
          │                 │
card_scanner_plus_core   card_scanner_plus_platform_interface
                            ▲                    ▲
          card_scanner_plus_ios      card_scanner_plus_android   (endorsed by default_package)
```

- **`card_scanner_plus_core`** is pure Dart with no Flutter. It holds the models,
  number-layout assembly, validation, brand registry, expiry, name and voting.
- **`card_scanner_plus_platform_interface`** holds `CardScannerPlatform`
  (a `PlatformInterface`), the Pigeon-generated messages, and the default
  implementation over those messages. It does **not** depend on core: native
  code reports text, not cards.
- **`card_scanner_plus_ios` / `_android`** run the camera, the preview texture
  and text recognition.
- **`card_scanner_plus`** is the app-facing package: the `CardScanner` entry
  point, `CardScannerController`, `ScanSession` (frames → core → votes →
  policy), and the widgets.

**Main rule:** native code only runs the camera and reads text. All card
logic lives once in Dart.

## 3. Public API (app-facing)

```dart
// Level 1: ready-made full-screen scanner
final CardScanOutcome outcome = await CardScanner.scan(context, options: CardScanOptions.standard);
switch (outcome) {
  case CardScanSuccess(:final card):
  case CardScanCancelled():
  case CardScanFailure(:final error):
}

// Level 2: the scanner inside your own screen
final controller = CardScannerController(options: …);   // ValueListenable<CardScanState>
CardScannerView(controller: controller, overlayBuilder: (context, state, cardRect) => …);
controller.start() / pause() / resume() / setTorch(true) / dispose();

// Level 3: headless
await CardScanner.scanImage(bytes);
const CardTextParser().parse(lines);                     // from core
```

**Models**

- **`ScannedCard`:**
  - `number` (`CardNumber`: `.formatted`, `.masked`, `.last4`, `.brand`)
  - `expiry` (`CardExpiry?`: `month`, `year`, `isExpired()`)
  - `holderName` (`String?`)
  - `brand`, `layout` (`row` | `column` | `grid`), and a confidence per field
  - `toString()` masks the number.
- **`CardScanOptions`:**
  - required and optional fields, plus a grace period for optional fields
  - timeout, `acceptExpired`
  - `validation`: `strict` (Luhn plus brand and length, the default) or
    `lenient` (no Luhn, but correct grouping and 5 agreeing frames)
  - haptics, `secureScreen` (Android `FLAG_SECURE`)
- **`CardScanState`** is sealed: Idle, RequestingPermission, Starting,
  Scanning(partial), Paused, Completed(card), Failed(error).
- **`CardScanError`** is sealed: permissionDenied, permissionRestricted,
  cameraUnavailable, timeout, unsupported, unknown.
- **`CardScannerTheme`** (a `ThemeExtension`) and **`CardScannerStrings`**
  (English defaults, every string can be overridden).

**Extension points (open/closed)**

- `CardBrandRegistry`: add or override networks and BIN ranges (Mada is built in).
- `FieldExtractor` and `CardTextParser`: replace or add extractors.
- `ScanPolicy`: decides when a scan is complete.
- `CardScannerPlatform.instance`: swap in a fake for tests.

## 4. Native ↔ Dart contract (Pigeon, Swift + Kotlin)

```
@HostApi
  checkPermission() / requestPermission() → PermissionStatus
  start(ScanConfig) → PreviewInfo { textureId, width, height, rotation }
  stop(), setPaused(bool), setTorch(bool), setRegionOfInterest(Rect)
  recognizeImage(Uint8List) → List<OcrLine>

@EventChannelApi
  ocrFrames() → OcrFrame { lines: [{ text, box, confidence }], imageSize, timestampMs }
```

Boxes are normalized (0–1) and rotated so the frame is upright. The layout
logic depends on this. Camera frames never cross the channel; only text does.

## 5. iOS (AVFoundation + Vision)

- **Camera:**
  - `AVCaptureSession`, back wide-angle camera, continuous autofocus.
  - Focus and exposure point of interest at the card frame; torch.
- **Preview:** `CVPixelBuffer` → `FlutterTexture`. The same buffer goes to
  Vision, so nothing is copied into Dart.
- **Text recognition:** `VNRecognizeTextRequest`:
  - `.accurate`, `recognitionLanguages = ["en-US"]`.
  - `usesLanguageCorrection = false`, because language correction damages
    digit runs.
  - `regionOfInterest` = the card frame plus about 10% padding.
  - Revision 2 is the iOS 15 baseline. Revision 3 is used behind
    `#available(iOS 16, *)`.
- **Not used:** `DataScannerViewController` (VisionKit). It requires iOS 16.
- **Backpressure:**
  - `alwaysDiscardsLateVideoFrames`, and frames are dropped while
    recognition is busy.
  - At most about 10 recognitions per second, on a serial queue.
  - Fall back to `.fast` when the device's thermal state rises.
- **Lifecycle:** pause in the background, handle session interruptions,
  release the texture on dispose.
- **Packaging:** podspec and `Package.swift`, both at iOS 15.1. No
  third-party pods.

## 6. Android (CameraX + ML Kit)

- **Camera:** CameraX `Preview` → Flutter `SurfaceProducer` texture.
- **Analysis:** `ImageAnalysis` with `STRATEGY_KEEP_ONLY_LATEST`.
- **Text recognition:** ML Kit `text-recognition` with the model bundled, so
  it works offline.
- **Output:** blocks are split into lines, with boxes rotated upright, so the
  parser gets the same shape of input as on iOS.
- **Versions:** minSdk 24, compile and target SDK 36. AGP 9.0.1, Kotlin 2.3.20.

## 7. Parsing pipeline (core)

### 7.1 Card number layouts

```
A: single row                  B: single column, 4 rows       C: 2 × 2
[####] [####] [####] [####]    [####]                         [####] [####]
                               [####]                         [####] [####]
                               [####]
                               [####]
```

1. **Split into digit groups.**
   - Split every line into groups of 3–6 digits and keep each group's box.
   - Repair misreads only inside digit runs: O→0, I/l→1, S→5, B→8, Z→2.
   - An unspaced 13–19 digit run is also a candidate.
2. **Clean up box borders.**
   - Strip `| [ ] ( ) ! I l` at the start or end of a group.
   - If a group has five digits starting or ending in `1` and its neighbours
     have four, keep both readings (for example `1####` and `####`). Luhn and
     the frame voting decide.
3. **Link neighbouring groups** by geometry:
   - *Same row:* vertical centres overlap by at least 60%, height is within
     ±25%, and the gap to the right is small relative to character width.
   - *Same column:* left edges or centres are aligned, height and width are
     similar, the groups run top to bottom, and the vertical gap is less than
     1.5× the group height.
   - *Next row* (layout C): the next row starts under the first group of the
     previous row.
4. **List possible numbers** in reading order (left→right, top→bottom). Keep
   known groupings only: 4-4-4-4, 4-6-5 (Amex), 4-4-4-4-3, and 13–19 digits.
5. **Score each candidate:** Luhn (strict mode), then brand and length match,
   then geometric regularity, then OCR confidence.
6. **Reject distractors:**
   - Phone numbers (`+966 …`, `800 …`) and printed chip or manufacturer codes.
   - The CVV: groups next to SECURITY CODE, CVV or CVC labels are excluded.
   - A trailing 3-digit group extends the number only if it is aligned with
     it. If a 16-digit reading already satisfies the brand's length, it wins.

### 7.2 Expiry date

- Formats `MM/YY`, `MM/YYYY`, `MM-YY`.
- **Label anchors:** VALID THRU, GOOD THRU, EXP, EXPIRY, EXP. DATE (including
  labels wrapped over two lines, `EXP.` / `DATE`), VALID FROM, MEMBER SINCE.
  The value is searched to the right of or below the label.
- A date with no separator (for example `1025`) counts only next to an
  expiry label.
- Without a label: take the latest plausible date, within −1 to +20 years of
  now.

### 7.3 Cardholder name

- **Candidates:** letters only (A–Z, space, `.` `-` `'`), 2–4 words, at most
  26 characters (the ISO 7813 limit).
- **Stoplist:** networks, card tiers, bank names, AUTHORISED SIGNATURE,
  SECURITY CODE, EXP DATE, website addresses, chip or manufacturer codes.
- **Position:** scored by distance from the number in any direction, because
  the name isn't always below it (on column layouts it is often to the right).

### 7.4 Brand

- IIN ranges and allowed lengths for Visa, Mastercard (including the 2-series),
  Amex, Discover, JCB, Diners, UnionPay and Maestro.
- **Mada** BIN table, which takes precedence on co-badged cards.
- `CardBrandRegistry` lets apps add or override entries without a release.

### 7.5 Voting across frames and completion

- `FieldVoter<T>` keeps a sliding window per field. A field locks after K
  agreeing reads: number 3 (5 in lenient mode), expiry 3, name 5. All are
  tunable.
- `ScanPolicy` completes when the required fields are locked, then waits up to
  a grace period for optional fields.

## 8. Default UI

- **Layout:**
  - Camera preview with an ID-1 card cutout (85.60 × 53.98 mm) and animated
    corners.
  - Live chips for detected fields, a hint, and torch and close buttons.
  - A permission-denied state with an "open Settings" callback.
- **Vertical cards:** a toggle switches the guide frame between landscape and
  portrait.
- **Behaviour:** works right-to-left; screen-reader labels and announcements
  when a field locks; optional haptics.
- **Customization:** everything can be overridden through `overlayBuilder`,
  `CardScannerTheme` and `CardScannerStrings`.

## 9. Example app

- **Style:** Material 3, its own colour scheme, light and dark, edge-to-edge.
- **Screens:**
  - Home.
  - Default scanner.
  - Custom scanner demo (`CardScannerView`).
  - Debug scanner: live boxes, group links, the detected layout, frames per
    second, recognition time, and votes per field.
  - Result card: masked number with a reveal toggle, confidence chips.
  - Settings.
- **Sample cards:** bundled images with made-up numbers (row, boxed column,
  2×2, Amex), for photo scanning on the simulator and emulator. `image_picker`
  is a dependency of the example only.
- **Privacy:** card data is never saved. Real card numbers never go into the
  repo, test fixtures or commit history.

## 10. Testing and quality

| Level | What |
|---|---|
| Core unit tests | Recorded OCR samples per layout, box-border artifacts, distractors (phone numbers, chip codes, CVV), wrapped labels, strict vs lenient validation |
| Contract | Platform interface against the Pigeon messages |
| Controller and widgets | `FakeCardScannerPlatform` replays recorded frames; golden tests of the overlay |
| Native | XCTest runs Vision on generated card images; Android unit tests for the mapping |
| Device | Manual acceptance on a physical iPhone; Android tested manually later |

`tool/check.sh` runs the toolchain check, the iOS 15.1 target check, format,
analyze (`--fatal-infos`) and tests, then builds iOS (no codesign) and an
Android APK.

## 11. Milestones

| # | Milestone | Done when |
|---|---|---|
| 0 | Workspace, code checks, LICENSE, READMEs, check script, example shell | `tool/check.sh` passes |
| 1 | Core: parsers, the three layouts, box-border cleanup, expiry labels, names, Mada, voting | All recorded samples pass |
| 2 | Platform interface, Pigeon contract, fake | Contract tests pass |
| 3 | iOS camera and recognition, plus a minimal example | Live scan of both layouts on an iPhone |
| 4 | Controller, view, page, theme, strings | Widget and golden tests pass |
| 5 | Android camera and recognition | Photo scans of both layouts pass on the emulator |
| 6 | Full example app | Runs on the iPhone and the emulator |
| 7 | Hardening, docs, `v0.1.0` tag | Acceptance checks pass |

## 12. Known toolchain notes

- **Xcode 27 minimum:** Xcode 27 accepts iOS deployment targets ≥ 15.0 only.
  Flutter 3.44's generated `Flutter.podspec` declares 13.0, so the example
  `Podfile` raises every pod below 15.1 up to 15.1 in `post_install`.
  Integrating apps need the same snippet (see the README).
- **iCloud-synced folders:** iCloud-synced folders (Desktop and Documents)
  break iOS codesigning of `Flutter.framework`, because iCloud adds extended
  attributes during signing. Keep the repo in a folder iCloud doesn't sync.
- **Swift Package Manager:** Flutter's Swift Package Manager integration is
  disabled on the development machine, so CocoaPods is the active path.
  `Package.swift` is maintained in parallel.
