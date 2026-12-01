# card_scanner_plus_android

The Android implementation of [`card_scanner_plus`](../card_scanner_plus). Apps
don't depend on it directly: `card_scanner_plus` endorses it, so Flutter adds
it automatically.

It serves the method and event channels described in
[PROTOCOL.md](../card_scanner_plus_platform_interface/PROTOCOL.md). Native
code only runs the camera and recognizes text; the card is parsed in Dart.

## Requirements

- Android 7.0 (API 24) or newer. Compiles against API 36.
- Nothing to add to the app: the plugin declares the `CAMERA` permission
  (asked for at runtime) and marks the camera as optional, so devices without
  one can still install the app and scan photos.
- About 11 MB per CPU architecture for ML Kit's bundled recognizer. Ship an
  App Bundle (`flutter build appbundle`) so each device downloads only its
  own architecture.

## How it works

| Concern | Approach |
|---|---|
| Camera | CameraX 1.7: the back camera with `Preview` and `ImageAnalysis`, about 1080p (720p or 4K on request), 16:9 |
| Lifecycle | Bound to a session-owned `LifecycleOwner` that follows the activity: the camera closes in the background (`interrupted: background`) and reopens in the foreground (`resumed`) |
| Preview | Rendered into a Flutter `SurfaceProducer` texture. With Impeller (an `ImageReader`), Dart rotates the raw buffer by `quarterTurns`; with a `SurfaceTexture` (Android 7–9, or Impeller off) the texture is already upright. The surface is provided again when the engine recreates it |
| Text recognition | ML Kit `text-recognition` 16 with the bundled Latin model: offline, no Play Services download. Each line of each block becomes one protocol line |
| Region of interest | ML Kit has none, so the frame is cropped to the region (the card guide plus padding) and rotated upright in one `Bitmap.createBitmap`. Boxes are mapped back to the whole upright image |
| Focus | Focus and exposure metering on the centre of the region of interest, without auto-cancel |
| Close focus | Phones with large sensors can't focus on a card held close. As on iOS, the camera zooms in (at most 3×) so a card filling about 80% of the preview sits beyond the lens's minimum focus distance, computed from the camera's characteristics (`CloseFocusZoom`) |
| Smoothness | `STRATEGY_KEEP_ONLY_LATEST` with `RGBA_8888` frames copied into a reused bitmap. Recognition runs on the analysis thread, so frames arriving meanwhile are dropped, and a limiter keeps to `maxFramesPerSecond` by the frames' sensor timestamps |
| Camera errors | "Camera in use" and other recoverable CameraX errors become `interrupted` / `resumed`. Fatal ones (disabled by policy, Do Not Disturb, stream configuration) send an `error` event and stop the session |
| Permission | `notDetermined` until the plugin first asks (remembered in shared preferences), then `denied` while Android still shows the prompt and `permanentlyDenied` after "Don't ask again" |
| Secure screen | `FLAG_SECURE` on the activity window while a session that asked for it runs; an app's own flag is left alone |
| Still images | `BitmapFactory` (JPEG, PNG, WebP, HEIC on Android 9+), downsampled to at most 3000 px on the long side, then the EXIF orientation is applied |

## Sources

| File | Role |
|---|---|
| `CardScannerPlusAndroidPlugin.kt` | Channel handlers, activity and permission wiring, secure screen; owns the session |
| `CameraSession.kt` | CameraX binding, texture, analysis and rate limiting, torch, focus, interruptions |
| `TextRecognizer.kt` | ML Kit recognition and line conversion; still-image decoding |
| `CameraPermission.kt` | Permission states in protocol terms, and the prompt |
| `SessionLifecycle.kt` | The lifecycle the camera binds to |
| `FrameGeometry.kt` | Buffer ↔ upright coordinate math (pure Kotlin) |
| `ScannerTypes.kt`, `ScannerRules.kt` | Wire types, EXIF transforms, frame-rate limiter, camera error rules (pure Kotlin) |

## Tests

JVM unit tests cover the wire types, the coordinate math for every rotation,
the permission states, EXIF orientations, the frame-rate limiter, the
camera error rules and the close-focus zoom:

```sh
tool/check.sh --android-tests                     # from the repo root
# or: cd example/android && ./gradlew :card_scanner_plus_android:testDebugUnitTest
```

On a device or emulator, the example's integration tests scan generated card
photos (row, boxed column, 2×2, Amex) and run a live camera session:

```sh
cd example
flutter test integration_test/photo_scan_test.dart -d emulator-5554
# The live session needs camera access granted first:
flutter test integration_test/camera_session_test.dart -d emulator-5554 --no-uninstall   # installs
adb shell pm grant dev.cardscannerplus.card_scanner_plus_example android.permission.CAMERA
flutter test integration_test/camera_session_test.dart -d emulator-5554 --no-uninstall
```

## Release builds

ML Kit creates its components by reflection, and R8 (full mode, the default
since AGP 8) strips the constructors it needs, so text recognition fails in
shrunk release builds. The plugin ships consumer rules
(`android/consumer-rules.pro`) that keep them; apps need nothing extra.

## License

MIT. See [LICENSE](../../LICENSE).
