# Architecture

This is the approved design for `card_scanner_kit`. It is the reference for
every milestone, so keep it updated when a decision changes.

## 1. Goals and constraints

| | Decision |
|---|---|
| Fields | Card number, expiry date, cardholder name, brand. **The CVV is never read.** |
| Number layouts | Single row, single column (four stacked groups, often boxed), 2×2 |
| Platforms | iOS **15.1+** and Android 7.0+ (API 24) in v1 |
| Toolchain | Flutter 3.44.7 / Dart 3.12.2 (pinned in `.fvmrc`); Xcode 27 |
| Names | Latin script only in v1 |
| Distribution | Open source on GitHub (MIT); five packages prepared for pub.dev ([PUBLISHING.md](PUBLISHING.md)) |
| Layout | Federated plugin, several packages in one pub workspace |
| Privacy | On-device only: no network, no stored frames, number masked in logs |
| iOS 15 verification | Enforced at build time (deployment target plus `#available`). Device testing runs on newer iOS |

Out of scope for v1: CVV, web and desktop, NFC, non-Latin names, server calls,
text rotated 90° relative to the camera.

## 2. Packages and dependency direction

```
                 app
                  │
         card_scanner_kit                  presentation → application
          │                 │
card_scanner_kit_core   card_scanner_kit_platform_interface
                            ▲                    ▲
          card_scanner_kit_ios      card_scanner_kit_android   (endorsed by default_package)
```

- **`card_scanner_kit_core`** is pure Dart with no Flutter. It holds the models,
  number-layout assembly, validation, brand registry, expiry, name and voting.
- **`card_scanner_kit_platform_interface`** holds `CardScannerPlatform`
  (a `PlatformInterface`), hand-written message classes, the default
  `MethodChannelCardScanner`, and `FakeCardScannerPlatform` for tests. It does
  **not** depend on core: native code reports text, not cards.
- **`card_scanner_kit_ios` / `_android`** run the camera, the preview texture
  and text recognition.
- **`card_scanner_kit`** is the app-facing package: the `CardScanner` entry
  point, `CardScannerController`, `ScanSession` (frames → core → votes →
  policy), and the widgets.

**Main rule:** native code only runs the camera and reads text. All card
logic lives once in Dart.

## 3. Public API (app-facing)

Implemented in `card_scanner_kit` (milestone 4).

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
controller.start() / pause() / resume() / reset() / stop() / setTorch(true) / dispose();

// Level 3: headless
await CardScanner.scanImage(bytes);                      // → CardScanOutcome
const CardTextParser().parse(lines);                     // from core
```

Layers inside the package: `src/application` (options, states, errors,
outcomes, `ScanSession`, `CardScannerController`) has no widgets;
`src/presentation` (view, overlay, page, theme, strings, geometry) depends on
it, never the reverse. `CardScanner` is the entry point over both.

**Models**

- **`ScannedCard`:**
  - `number` (`CardNumber`: `.formatted`, `.masked`, `.last4`, `.brand`)
  - `expiry` (`CardExpiry?`: `month`, `year`, `isExpired()`)
  - `holderName` (`String?`)
  - `brand`, `layout` (`row` | `column` | `grid`), and a confidence per field
  - `toString()` masks the number.
- **`CardScanOptions`:**
  - `requiredFields` (the number is always required), `optionalFields`,
    `gracePeriod` (1.5 s), or a custom `policy`
  - `timeout` (none by default), `acceptExpired` (true by default)
  - `validation`: `strict` (Luhn plus brand and length, the default) or
    `lenient` (no Luhn, but correct grouping and 5 agreeing frames);
    `brands`, `thresholds`
  - `cardOrientation` (landscape or portrait guide), `restrictToGuide`
    (region of interest)
  - `haptics`, `secureScreen` (Android `FLAG_SECURE`), `resolution`,
    `recognitionMode`, `maxFramesPerSecond`
- **`CardScanState`** is sealed: `CardScanIdle`, `CardScanRequestingPermission`,
  `CardScanStarting`, `CardScanScanning` (preview, progress, last frame,
  interrupted), `CardScanPaused`, `CardScanCompleted` (card),
  `CardScanFailed` (error). `preview` is set whenever the camera runs.
- **`CardScanError`** is sealed: `CardScanPermissionDenied` (`permanently`),
  `CardScanPermissionRestricted`, `CardScanCameraUnavailable`,
  `CardScanTimeout`, `CardScanCardExpired` (from `acceptExpired`),
  `CardScanNotFound` and `CardScanInvalidImage` (photos only),
  `CardScanUnsupported`, `CardScanUnknownError`.
- **`CardScannerTheme`** (a `ThemeExtension`; every value optional, the
  widget's theme beats the app theme's) and **`CardScannerStrings`**
  (English defaults, every string can be overridden).

**Controller rules**

- `start()` checks permission and asks only when the system still can, then
  starts the camera with the current region of interest. Calling it again
  restarts with fresh votes. Failures become `CardScanFailed`; nothing
  throws.
- A completed scan, a timeout and an expired card pause recognition but keep
  the camera running, so `reset()` scans again instantly. Camera and
  permission failures release the camera; `start()` tries again.
- The timeout counts scanning time only: it restarts after a pause, a reset
  or a camera interruption.
- Changing options that affect parsing or voting forgets the votes; the
  orientation and region apply immediately; camera settings apply at the
  next `start()`.
- A slow `start()` checks a generation counter after every `await`, so a
  `stop()` or `dispose()` in the meantime wins.

**Extension points (open/closed)**

- `CardBrandRegistry`: add or override networks and BIN ranges (Mada is built in).
- `FieldExtractor` and `CardTextParser`: replace or add extractors.
- `ScanPolicy`: decides when a scan is complete (`CardScanOptions.policy`).
- `overlayBuilder`, with `CardScannerOverlay` and `PreviewGeometry` as
  building blocks.
- `CardScannerPlatform.instance`: swap in a fake for tests.

## 4. Native ↔ Dart contract (plain channels, Swift + Kotlin)

No code generator: v1 uses a plain `MethodChannel` and `EventChannel` with
`StandardMessageCodec` and hand-written Dart message classes (decided at
milestone 2 instead of Pigeon). The full wire contract, written for the Swift
and Kotlin implementers, is
[`packages/card_scanner_kit_platform_interface/PROTOCOL.md`](../packages/card_scanner_kit_platform_interface/PROTOCOL.md).
Contract tests pin the Dart side to it.

```
method channel  dev.cardscannerkit/scanner
  checkPermission() / requestPermission() → permission name
  openAppSettings() → bool
  start(config) → { textureId, width, height, quarterTurns, hasTorch }
  stop(), setPaused({paused}), setTorch({enabled}), setRegionOfInterest({region})
  recognizeImage({bytes}) → frame

event channel   dev.cardscannerkit/scanner/events
  { type: frame, frame: { lines: [{ text, box, confidence? }], imageWidth, imageHeight, timestampMs, recognitionMs? } }
  { type: interrupted, reason } · { type: resumed } · { type: error, code, message }
```

- Boxes are `[left, top, width, height]`, normalized (0–1) to the whole
  upright image with a top-left origin. The layout logic depends on this.
- The frame JSON is also the core fixture format, so recordings replay
  through the fake platform unchanged.
- Failures are `PlatformException`s whose codes map to `ScannerErrorCode`.
  Session failures arrive as `ScannerErrorEvent`s, not stream errors.
- Camera frames never cross the channel; only text does.

## 5. iOS (AVFoundation + Vision)

Implemented in `card_scanner_kit_ios` (milestone 3).

- **Camera:**
  - `AVCaptureSession` with the back wide-angle camera. The session preset
    follows `resolution` (720p, 1080p by default, or 4K).
  - Continuous autofocus restricted to near range. Focus and exposure points
    follow the centre of the region of interest; portrait points are
    converted to the sensor's landscape coordinates.
  - **Close-focus zoom:** newer iPhones can't focus on a card held close.
    The session zooms (at most 3×) so a card filling about 80% of the
    preview width sits beyond the lens's minimum focus distance. This is
    Apple's barcode-scanning technique, applied to an ID-1 card.
  - Torch through `setTorch`; it is turned off on stop.
- **Preview:** BGRA `CVPixelBuffer`s, rotated to portrait by the capture
  connection (`videoRotationAngle` on iOS 17+, `videoOrientation` before),
  are served by a `FlutterTexture`, so `quarterTurns` is 0. The same buffer
  goes to Vision. Nothing is copied into Dart.
- **Text recognition:** `VNRecognizeTextRequest`:
  - `.accurate` (or `.fast` on request and when the thermal state is serious
    or critical), `recognitionLanguages = ["en-US"]`.
  - `usesLanguageCorrection = false`, because language correction damages
    digit runs.
  - `regionOfInterest` from Dart: the card guide plus 12% padding.
  - Revision 2 is the iOS 15 baseline. Revision 3 is used behind
    `#available(iOS 16, *)`.
  - Vision boxes (bottom-left origin, relative to the region of interest)
    are converted to the protocol's boxes (top-left origin, whole image).
- **Not used:** `DataScannerViewController` (VisionKit). It requires iOS 16.
- **Backpressure:**
  - `alwaysDiscardsLateVideoFrames`. A frame is recognized only when the
    previous recognition has finished and the frame-rate cap (default 10 per
    second) allows it. Recognition runs on its own serial queue.
  - Timestamps come from the sample buffers' presentation times.
- **Lifecycle:** session interruptions (background, camera in use, system
  pressure) become `interrupted` and `resumed` events. A runtime error sends
  an `error` event and stops the session; a media-services reset restarts it.
  Detaching from the engine stops the session and releases the texture.
- **Packaging:** podspec and `Package.swift`, both at iOS 15.1. Only system
  frameworks.
- **Name clash:** the iOS 18 SDK adds `Vision.NormalizedRect`, so the
  plugin's box type is `NormalizedBox`, matching the Dart name.

## 6. Android (CameraX + ML Kit)

Implemented in `card_scanner_kit_android` (milestone 5).

- **Camera:**
  - CameraX 1.7, back camera, `Preview` and `ImageAnalysis` with a 16:9
    resolution selector near the requested resolution (1080p by default).
  - Bound to a `SessionLifecycle` the session owns. It is resumed while the
    session runs and the activity is started, so the camera closes in the
    background and reopens in the foreground, with `interrupted` /
    `resumed` events.
  - Focus and exposure metering on the centre of the region of interest
    (converted to buffer coordinates), without auto-cancel.
  - Torch through `CameraControl.enableTorch`; unbinding turns it off.
  - **Close-focus zoom,** as on iOS: from the minimum focus distance, focal
    length and sensor size (`CameraInfo.cameraCharacteristics`), zoom so a
    card filling 80% of the preview's short side is in focus; at most 3×,
    never for fixed-focus or uncalibrated lenses.
- **Preview:** a Flutter `SurfaceProducer`. With Impeller it is backed by an
  `ImageReader` that shows the raw sensor-oriented buffer, so `start` reports
  the buffer size and `quarterTurns` = sensor rotation ÷ 90 and Dart rotates
  it. A `SurfaceTexture` producer (Android 7–9, or Impeller off) applies the
  camera's transform, so `start` reports the upright size and 0 turns. Both
  were checked on the emulator. When the engine recreates the surface (after
  the background), the session asks CameraX for a new surface request.
- **Analysis:** `STRATEGY_KEEP_ONLY_LATEST`, `RGBA_8888`, copied into a
  reused bitmap (no full-size allocation per frame). Recognition runs
  on the single analysis thread, so frames that arrive meanwhile are dropped;
  `FrameRateLimiter` caps it at `maxFramesPerSecond` by sensor timestamps.
- **Region of interest:** ML Kit has none. The upright region is converted to
  buffer pixels, and one `Bitmap.createBitmap` crops and rotates it upright;
  ML Kit's boxes are then mapped back to the whole upright image
  (`FrameGeometry`, unit-tested for all four rotations).
- **Text recognition:** ML Kit `text-recognition` 16.0.1 with the bundled
  Latin model, so it works offline. Each line of each block becomes one
  protocol line; its confidence is sent when ML Kit reports one.
- **Permission:** Android has no "never asked" state. The plugin remembers
  whether it has asked; after a denial, `shouldShowRequestPermissionRationale`
  separates `denied` from `permanentlyDenied`.
- **Errors:** CameraX "camera in use" and other recoverable errors become
  interruptions. Disabled-by-policy, Do Not Disturb, stream configuration
  and fatal errors send `error` and stop the session.
- **Still images:** `BitmapFactory`, downsampled to ≤ 3000 px on the long
  side, then the EXIF orientation is applied (`ExifTransform`).
- **Versions:** minSdk 24, compile and target SDK 36. AGP 9.0.1, Kotlin
  2.3.20. `androidx.core` stays at 1.17, the newest release for API 36.
- **Release builds:** consumer R8 rules keep the ML Kit components it
  creates by reflection; without them recognition fails once shrunk.
- **Size:** ML Kit's bundled recognizer is about 11 MB per CPU architecture;
  apps should ship App Bundles.

## 7. Parsing pipeline (core)

### 7.1 Card number layouts

```
A: single row                  B: single column, 4 rows       C: 2 × 2
[####] [####] [####] [####]    [####]                         [####] [####]
                               [####]                         [####] [####]
                               [####]
                               [####]
```

Implemented in `CardNumberExtractor`.

1. **Split into digit groups** (`DigitTokenizer`).
   - Split every line at spaces and dashes, and keep each group's box. A
     group's box is estimated from its character offsets in the line, because
     card digits and spaces have roughly equal widths.
   - Repair misreads only inside digit groups: O/o/Q/D→0, I/l/i/|/!→1, Z→2,
     S→5, G/b→6, T→7, B→8, g/q→9. A group made mostly of repaired letters is
     kept only when the same line has a real digit group.
   - An unspaced 13–19 digit run is also a candidate.
2. **Clean up box borders.**
   - `[ ] ( ) { } < >` and punctuation are dropped at a group's edges. A lone
     `|` or `1` between groups is ignored.
   - `| ! I l i 1` at an edge may be a border or a real `1`, so each group
     keeps up to four readings (for example `|4464|` reads as `144641`,
     `44641`, `14464` and `4464`). The grouping, the Luhn check and the frame
     voting decide. Each removed edge character lowers the score slightly.
3. **Link neighbouring groups** by geometry (`LayoutTolerances`). Horizontal
   limits are in character or group widths and vertical limits in group
   heights, so they don't depend on the aspect ratio or the framing.
   - *Same row:* the groups share at least 60% of the shorter height, heights
     are within ±25%, and the gap is between −0.5 and 3 character widths.
     Groups the recognizer returned as separate lines are joined this way.
   - *Same column:* the lower group starts within 1.5× the group height below
     the upper one, heights are within ±25%, widths within ±35%, and the left
     edges or centres are within 30% of the width. The comparison uses each
     group's box without border characters.
   - *Grid* (layout C): pairs of neighbouring groups linked as a column, both
     groups of the pair aligned.
4. **List possible numbers** in reading order (left→right, top→bottom).
   - *Rows:* any run of up to 8 groups, as an exact grouping, a grouping with
     missing spaces (8-4-4, or one unspaced run) or, with a valid Luhn check,
     any other split of 13–19 digits.
   - *Columns and grids:* exact groupings only.
   - Known groupings (`CardGroupings`): 4-4-4-4, 4-6-5 (Amex), 4-6-4
     (Diners), 4-4-5 and 4-4-4-4-3.
5. **Validate and score.**
   - *Strict:* Luhn, and a length the network issues (13–19 digits for an
     unknown network).
   - *Lenient:* Luhn, or an exact grouping with a valid length.
   - *Score:* Luhn 0.35, known network 0.15, grouping 0.15 (exact) or 0.08
     (merged), regularity of heights and spacing 0.10, recognizer confidence
     0.25, minus 0.04 per repaired letter and 0.03 per removed border.
6. **Reject distractors.**
   - Lines with `+` before a digit, or with TEL, PHONE, CALL, FAX, HOTLINE,
     MOBILE, WHATSAPP or TOLL, are skipped.
   - The CVV: groups after a CVV, CVC, CID, CSC or SECURITY CODE label on the
     same line, and groups of up to 4 digits just right of or below such a
     label, are excluded.
   - Small printed codes don't link with the number, because their heights
     differ.
   - If the best reading has more than 16 digits and its 16-digit prefix is
     also acceptable, the 16-digit reading wins.

Measured cost: 30–70 µs per frame on the development machine.

### 7.2 Expiry date

Implemented in `ExpiryExtractor`.

- Formats `MM/YY`, `MM/YYYY`, `MM-YY`, with digit repair (`O8/2S` → 08/25).
- **Expiry labels:** VALID THRU, GOOD THRU, VALID UNTIL, THRU, EXP, EXPIRY,
  EXPIRES, EXP. DATE, MONTH/YEAR, MM/YY. **Start labels** (dates ignored):
  VALID FROM, MEMBER SINCE, FROM, SINCE, ISSUED.
- A date takes the closest label before it on the same line. Otherwise it
  takes the nearest label it sits to the right of (within 12 label
  characters) or below (within 2 label heights). The vertical band beside a
  label is one label height taller on each side, so labels wrapped over two
  lines (`EXP.` above `DATE`) work.
- A date with no separator (`1029`) counts only next to an expiry label.
- A date overlapping a number group is ignored.
- Dates outside −1 to +20 years of now are ignored.
- Score: same-line label 0.9, nearby label 0.85, no label 0.6. Ties go to
  the latest date.

### 7.3 Cardholder name

Implemented in `HolderNameExtractor`.

- **Candidates:** Latin letters (plus `.` `-` `'`), 2–5 words, at most 26
  characters (the ISO/IEC 7813 limit), at least 4 letters. Five words allow
  names such as `MOHAMMED BIN ALI AL SAUD`. When the recognizer joins the
  name with a date on one line, the words before the first digit are used.
- **Stoplist** (`defaultHolderNameStopWords`): networks, card tiers, printed
  labels and legal text, and bank names. Arabic name particles (`AL`, `BIN`,
  `ABU`) are deliberately not on it.
- **Score:** word count, upper case, height similar to the digits (0.4–1.15×),
  and distance from the number in any direction, measured in group widths
  and heights. On column layouts the name is often to the right of the
  number.

### 7.4 Brand

- IIN ranges and allowed lengths for Visa, Mastercard (including the
  2-series), Amex, Discover, JCB, Diners, UnionPay (including 8100–8171) and
  Maestro. The 622126–622925 co-branded range resolves to UnionPay.
- **Mada:** the 97 BINs published in Checkout.com's Mada documentation
  (2025-01-31), at a higher priority, so Mada wins on co-badged Visa and
  Mastercard cards.
- Precedence: highest priority, then longest matching prefix, then the rule
  listed first. `CardBrandRegistry.extend` puts new rules first;
  `without(brand)` removes a network.

### 7.5 Voting across frames and completion

- `FieldVoter<T>` keeps the last 10 reads per field. A field locks once one
  value appears K times among them: number 3 (5 in lenient mode), expiry 3,
  name 5 (`VotingThresholds`). A locked value never changes until reset.
- `CardScanAggregator` records lock times, the average confidence of the
  agreeing reads and the most common layout, and exposes `ScanProgress` for
  live UI.
- `RequiredFieldsPolicy` completes when the required fields (always
  including the number) are locked, then waits up to a grace period
  (default 1.5 s) for optional fields.

## 8. Default UI

Implemented in milestone 4 (`CardScannerPage`, `CardScannerView`,
`CardScannerOverlay`).

- **Layout:**
  - Camera preview covering the screen, with an ID-1 card cutout
    (85.60 × 53.98 mm) centred at 40% of the height.
  - Corners animate as the scan progresses: they grow when a number is seen,
    then turn green when it is confirmed. Implicit animations only (no
    endless loops), switched off when the platform asks to reduce motion.
  - A hint pill and a chip per field under the cutout. The number chip shows
    only the last four digits.
  - Top bar on the page: close, title, orientation toggle, torch (only when
    the camera has one).
- **Failures:** missing permission ("Allow camera", or "Open Settings" after a
  permanent denial), restricted camera, busy camera, timeout, expired card
  and unknown errors each show a card with the right action. After the user
  allows camera access in Settings and comes back, scanning starts on its own.
- **Outcome rules (page):** success closes after 400 ms on the green frame;
  closing while scanning is a cancellation; closing while a failure shows
  returns that failure; a timeout closes at once with the failure. System
  back behaves like the close button.
- **Vertical cards:** the orientation toggle switches the guide frame between
  landscape and portrait and updates the region of interest.
- **Behaviour:** works right to left (digits and dates stay left to right);
  screen-reader labels on the frame, chips and buttons; the hint is a live
  region; each confirmed field and the completed scan are announced with
  `SemanticsService.sendAnnouncement`; optional haptics on success.
- **Customization:** `overlayBuilder`, `CardScannerTheme` (13 values) and
  `CardScannerStrings`.

## 9. Example app

Implemented in milestone 6 (`example/`).

- **Style:** Material 3 with an indigo seed, light, dark or system, drawn
  edge to edge (transparent system bars). One widget per file; no widget
  helper methods.
- **State:** `ExampleSettings` (immutable) in a `ValueNotifier`, provided by
  `SettingsScope` (an `InheritedNotifier`). In memory only.
- **Screens:**
  - Home: the ready-made scanner (`CardScanner.scan` with the settings'
    options and, optionally, a branded `CardScannerTheme`) and the other
    screens.
  - Result: the card drawn in its network's colours, masked until revealed;
    details, Luhn check and confidence per field. Pops with a
    `ResultAction` (scan again or done).
  - Scan a photo: `CardScanner.scanImage` on a gallery or camera photo
    (`image_picker`, behind a `PhotoPicker` interface for tests) or on a
    sample card.
  - Custom scanner: `CardScannerView` with an app-defined overlay (a frame
    that fills as fields lock, and a checklist panel); failures reuse
    `CardScannerOverlay`.
  - Debug scanner: text boxes, the parser's fields, the number's groups
    linked in reading order with the layout found, votes per field,
    frames per second and recognition time.
  - Settings: required fields, validation, time limit, expired cards, frame
    orientation, region, resolution, haptics, theme, branded scanner.
- **Sample cards:** four made-up cards (row, boxed column, 2×2, Amex 4-6-5)
  drawn in code by `SampleCardPainter`, for thumbnails and as PNG photos.
  Drawn rather than bundled as images: no binary files, and the made-up
  numbers stay visible in the source. The integration tests read each one on
  both platforms.
- **Privacy:** card data is never saved. Real card numbers never go into the
  repo, test fixtures or commit history.

## 10. Testing and quality

| Level | What |
|---|---|
| Core unit tests | Synthetic recorded OCR samples per layout (`test/fixtures`, replayed through parser, voting and policy), box-border artifacts, distractors (phone numbers, small codes, CVV), wrapped labels, strict vs lenient validation |
| Contract | `MethodChannelCardScanner` against mocked channels: every method's arguments and results, every event type, every error code (`PROTOCOL.md`) |
| Controller and widgets | `FakeCardScannerPlatform` drives the controller (every state, timeout with `fake_async`, races), the view, the page and every outcome; golden tests of the page in each state (`test/goldens`) |
| Native | XCTests in `example/ios/RunnerTests`: wire types, coordinate conversion, permission and interruption mapping, channel replies, and Vision on generated card images (row, boxed column, region of interest, EXIF rotation). Android JVM unit tests (`./gradlew :card_scanner_kit_android:testDebugUnitTest`, or `tool/check.sh --android-tests`): wire types, coordinate math for every rotation, permission states, EXIF orientations, frame-rate limit, camera error rules |
| Example app | Widget tests for every screen and golden images of each in light and dark mode (`example/test/goldens`) |
| Integration | `example/integration_test`: generated card photos (row, boxed column, 2×2, Amex, no card, invalid bytes) through the real plugin on an emulator, simulator or device (`tool/check.sh --integration <device>`), and a live camera session |
| Device | Manual acceptance on a physical iPhone; on Android, the emulator for now and a phone later |

`tool/check.sh` runs the toolchain check, the iOS 15.1 target check, format,
analyze (`--fatal-infos`) and tests, then builds iOS (no codesign) and an
Android APK.

## 11. Milestones

All done. `v0.1.0` was the internal release; `v1.0.0` is the first public
release, renamed from `card_scanner_plus` (taken on pub.dev) to
`card_scanner_kit`.

| # | Milestone | Done when | Status |
|---|---|---|---|
| 0 | Workspace, code checks, LICENSE, READMEs, check script, example shell | `tool/check.sh` passes | Done |
| 1 | Core: parsers, the three layouts, box-border cleanup, expiry labels, names, Mada, voting | All recorded samples pass | Done |
| 2 | Platform interface, channel protocol, fake | Contract tests pass | Done |
| 3 | iOS camera and recognition, plus a minimal example | Live scan of both layouts on an iPhone | Done |
| 4 | Controller, view, page, theme, strings | Widget and golden tests pass | Done |
| 5 | Android camera and recognition | Photo scans of both layouts pass on the emulator | Done |
| 6 | Full example app | Runs on the iPhone and the emulator | Done |
| 7 | Hardening, docs, `v0.1.0` tag | Acceptance checks pass ([ACCEPTANCE.md](ACCEPTANCE.md)) | Done |

## 12. Known toolchain notes

- **Xcode 27 minimum:** Xcode 27 accepts iOS deployment targets ≥ 15.0 only.
  Flutter 3.44's generated `Flutter.podspec` declares 13.0, so the example
  `Podfile` raises every pod below 15.1 up to 15.1 in `post_install`.
  Integrating apps need the same snippet (see the README).
- **iCloud-synced folders:** iCloud-synced folders (Desktop and Documents)
  break iOS codesigning of `Flutter.framework`, because iCloud adds extended
  attributes during signing. Keep the repo in a folder iCloud doesn't sync.
- **R8 and ML Kit:** see §6, Release builds.
- **Swift Package Manager:** Flutter's Swift Package Manager integration is
  disabled on the development machine, so CocoaPods is the active path.
  `Package.swift` is maintained in parallel.
