# card_scanner_plus_platform_interface

The contract between `card_scanner_plus` and its native implementations.

Native code only runs the camera and recognizes text. It never parses card
data; that happens in Dart, in
[`card_scanner_plus_core`](../card_scanner_plus_core), so iOS and Android
behave the same.

## What a platform implementation provides

`CardScannerPlatform` has these members:

| Member | Purpose |
|---|---|
| `checkPermission()`, `requestPermission()`, `openAppSettings()` | Camera permission (`ScannerPermissionStatus`) and a shortcut to Settings |
| `start(ScannerConfig)` → `ScannerPreview` | Starts the camera, renders into a Flutter `Texture` |
| `stop()`, `setPaused()`, `setTorch()`, `setRegionOfInterest()` | Session control |
| `events` | `RecognizedTextEvent` per frame, plus `ScannerInterruptedEvent`, `ScannerResumedEvent` and `ScannerErrorEvent` |
| `recognizeImage(bytes)` → `RecognizedTextFrame` | Text in a still image |

Failures throw `CardScannerException` with a `ScannerErrorCode`.

## Wire protocol

The default implementation, `MethodChannelCardScanner`, talks to native code
over a plain method channel and event channel with hand-written message
classes (no code generator). Both the iOS and Android packages serve it. The
exact messages are in [PROTOCOL.md](PROTOCOL.md), and the contract tests in
`test/method_channel_card_scanner_test.dart` keep the Dart side in line.

The frame format is also the format of the recorded fixtures in
`card_scanner_plus_core`, so `RecognizedTextFrame.fromWire(jsonDecode(...))`
replays a recording.

## Testing

`package:card_scanner_plus_platform_interface/testing.dart` provides
`FakeCardScannerPlatform`: an in-memory platform with no camera that follows
the same rules as the native ones.

```dart
final fake = FakeCardScannerPlatform();
CardScannerPlatform.instance = fake;

// Drive the app-facing API, then feed it text:
fake.emitLines([RecognizedTextLine('4242 4242 4242 4242', box)]);
await fake.replay(recordedFrames); // 100 ms apart, works with fake time
fake.emitInterrupted();
fake.emitError(const CardScannerException(ScannerErrorCode.cameraUnavailable));
```

It records calls (`calls`, `config`, `isRunning`, `isPaused`, `isTorchOn`)
and can be set up to fail (`startError`, `imageError`) or to deny
permission (`permission`, `permissionAfterRequest`).

## Implementations

| Platform | Package |
|---|---|
| iOS 15.1+ | [`card_scanner_plus_ios`](../card_scanner_plus_ios) |
| Android 7.0+ (API 24) | [`card_scanner_plus_android`](../card_scanner_plus_android) |

## License

MIT. See [LICENSE](../../LICENSE).
