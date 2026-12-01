# card_scanner_plus_ios

The iOS implementation of [`card_scanner_plus`](../card_scanner_plus).

> Status: scaffold only (milestone 0). The plugin registers but does nothing
> yet. The camera and Vision pipeline land in milestone 3.

## Requirements

- iOS **15.1** or newer (deployment target).
- `NSCameraUsageDescription` in the host app's `Info.plist`.

## Design

| Concern | Approach |
|---|---|
| Camera | `AVCaptureSession`, back wide-angle camera, continuous autofocus, focus and exposure aimed at the card frame |
| Preview | Camera frames go into a `FlutterTexture`; nothing is copied into Dart |
| Text recognition | Apple Vision `VNRecognizeTextRequest`: accurate level, `en-US`, language correction off, region of interest set to the card frame |
| iOS 15 vs 16+ | The iOS 15 recognizer revision is the baseline. Newer revisions are used only behind `#available` |
| Smoothness | Late frames are discarded and frames are dropped while recognition is busy. About 10 recognitions per second on a serial queue, falling back to fast mode when the device gets hot |
| Lifecycle | Pauses in the background, handles session interruptions, releases the texture on dispose |

There are no third-party dependencies; only system frameworks are used.

## Packaging

The plugin ships with both a CocoaPods spec (`ios/card_scanner_plus_ios.podspec`)
and a Swift package (`ios/card_scanner_plus_ios/Package.swift`). Both declare
iOS 15.1, and `tool/check.sh` fails if they drift apart.

## License

MIT. See [LICENSE](../../LICENSE).
