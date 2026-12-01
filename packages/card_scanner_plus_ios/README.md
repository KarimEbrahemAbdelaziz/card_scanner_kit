# card_scanner_plus_ios

The iOS implementation of [`card_scanner_plus`](../card_scanner_plus). Apps
don't depend on it directly: `card_scanner_plus` endorses it, so Flutter adds
it automatically.

It serves the method and event channels described in
[PROTOCOL.md](../card_scanner_plus_platform_interface/PROTOCOL.md). Native
code only runs the camera and recognizes text; the card is parsed in Dart.

## Requirements

- iOS **15.1** or newer (deployment target).
- `NSCameraUsageDescription` in the host app's `Info.plist`.
- Portrait UI while scanning. The camera frames are rotated to portrait.

## How it works

| Concern | Approach |
|---|---|
| Camera | `AVCaptureSession` with the back wide-angle camera at 1080p (configurable). Continuous autofocus limited to near range. Focus and exposure aim at the centre of the region of interest |
| Close focus | Newer iPhones can't focus on a card held close. The session zooms in just enough (at most 3×) for a card filling about 80% of the preview to sit beyond the lens's minimum focus distance |
| Preview | BGRA frames, rotated to portrait by the capture connection, go into a `FlutterTexture`. Camera images never cross the channel |
| Text recognition | `VNRecognizeTextRequest`: accurate level, `en-US`, language correction off, region of interest from Dart. Revision 2 on iOS 15, revision 3 on iOS 16+ |
| Coordinates | Vision's boxes (bottom-left origin, relative to the region of interest) are converted to the protocol's boxes: top-left origin, relative to the whole upright image |
| Smoothness | Late frames are discarded. A frame is recognized only when the previous recognition has finished and the frame-rate cap allows it. The fast level is used when the device runs hot |
| Interruptions | Session interruptions (background, camera in use, system pressure) become `interrupted` / `resumed` events. Runtime errors become an `error` event and stop the session. A media-services reset restarts it |
| Still images | ImageIO decodes JPEG, PNG or HEIC and applies the EXIF orientation before Vision runs |

Only system frameworks are used: AVFoundation, CoreMedia, CoreVideo, ImageIO
and Vision.

## Sources

| File | Role |
|---|---|
| `CardScannerPlusIosPlugin.swift` | Channel handlers; owns the session |
| `CameraSession.swift` | Capture pipeline, texture, rate limiting, torch, focus, interruptions |
| `TextRecognizer.swift` | Vision request and coordinate conversion; still images |
| `CameraPermission.swift` | Permission states in protocol terms |
| `ScannerTypes.swift` | Wire types: configuration, boxes, lines, errors |

## Tests

XCTests live in the example app (`example/ios/RunnerTests`). They cover the
wire types, coordinate conversion, permission and interruption mapping, the
channel replies, and Vision itself on generated card images (a row, a boxed
column, a region of interest, and an EXIF-rotated photo).

```sh
cd example
flutter build ios --config-only
xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:RunnerTests
```

## Packaging

The plugin ships with both a CocoaPods spec (`ios/card_scanner_plus_ios.podspec`)
and a Swift package (`ios/card_scanner_plus_ios/Package.swift`). Both declare
iOS 15.1, and `tool/check.sh` fails if they drift apart.

## License

MIT. See [LICENSE](../../LICENSE).
