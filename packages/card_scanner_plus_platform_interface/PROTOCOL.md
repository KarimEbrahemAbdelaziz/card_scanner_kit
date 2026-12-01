# Platform channel protocol (v1)

This is the contract between `MethodChannelCardScanner` (Dart) and the native
implementations in `card_scanner_plus_ios` (Swift) and
`card_scanner_plus_android` (Kotlin). There is no code generator: both sides
are written by hand against this document, and
`test/method_channel_card_scanner_test.dart` pins the Dart side to it.
Change both together.

## Channels

| Kind | Name | Codec |
|---|---|---|
| Method channel | `dev.cardscannerplus/scanner` | `StandardMessageCodec` (the default) |
| Event channel | `dev.cardscannerplus/scanner/events` | `StandardMessageCodec` |

Reply to calls and send events on the platform's main thread.

## Value shapes

| Name | Shape | Notes |
|---|---|---|
| **Box** | `[left, top, width, height]` (4 numbers) | Normalized 0–1 relative to the **whole upright image**, origin **top-left**. Vision's boxes have a bottom-left origin and are relative to the region of interest: convert them. |
| **Number** | int or double | Dart accepts either for any numeric field. Fields documented as *int* must be whole. |
| **Line** | `{"text": String, "box": Box, "confidence": double?}` | Omit `confidence` (or send null) when the recognizer has none. One entry per recognized **line**, not per block or word. |
| **Frame** | `{"lines": [Line], "imageWidth": int, "imageHeight": int, "timestampMs": int, "recognitionMs": int?}` | Image size in pixels of the upright image. `timestampMs` counts from the start of the session, monotonically. `recognitionMs` is the recognition time, for diagnostics. |

## Methods

| Method | Arguments | Result | Errors |
|---|---|---|---|
| `checkPermission` | none | Permission name | |
| `requestPermission` | none | Permission name | |
| `openAppSettings` | none | bool, whether Settings opened | |
| `start` | Config | Preview | `permissionDenied`, `permissionRestricted`, `cameraUnavailable` |
| `stop` | none | null | |
| `setPaused` | `{"paused": bool}` | null | `notStarted` |
| `setTorch` | `{"enabled": bool}` | null | `notStarted`, `unsupported` (no torch) |
| `setRegionOfInterest` | `{"region": Box or null}` | null | `notStarted` |
| `recognizeImage` | `{"bytes": Uint8List}` (JPEG, PNG or HEIC) | Frame | `invalidImage`, `recognitionFailed` |

**Config** (argument of `start`):

```json
{
  "resolution": "high",
  "regionOfInterest": [0.05, 0.3, 0.9, 0.4],
  "maxFramesPerSecond": 10,
  "recognitionMode": "accurate",
  "secureScreen": false
}
```

| Field | Values | Meaning |
|---|---|---|
| `resolution` | `medium` (~1280×720), `high` (~1920×1080), `veryHigh` (~3840×2160) | Pick the closest supported size. Treat unknown values as `high`. |
| `regionOfInterest` | Box or null | Recognize text only here; null is the whole image. Also the focus and exposure point (its centre). |
| `maxFramesPerSecond` | int, 1–30 | The most recognitions per second. |
| `recognitionMode` | `accurate`, `fast` | iOS: Vision recognition level. Android: ignored. |
| `secureScreen` | bool | Android: set `FLAG_SECURE` on the activity window while the session runs. iOS: ignored. |

**Preview** (result of `start`):

```json
{ "textureId": 7, "width": 1920, "height": 1080, "quarterTurns": 0, "hasTorch": true }
```

`width` and `height` are the texture buffer's size in pixels. `quarterTurns`
(0–3) is how many clockwise quarter turns Dart must apply to show the
texture upright. Send 0 when the native side already rotates the buffer.

**Permission names:** `notDetermined`, `granted`, `denied`,
`permanentlyDenied`, `restricted`.

| Platform state | Name |
|---|---|
| iOS `.notDetermined` | `notDetermined` |
| iOS `.authorized` | `granted` |
| iOS `.denied` | `permanentlyDenied` (iOS never prompts twice) |
| iOS `.restricted` | `restricted` |
| Android granted | `granted` |
| Android not granted, never requested | `notDetermined` (remember "requested" in shared preferences) |
| Android not granted, `shouldShowRequestPermissionRationale` true | `denied` |
| Android not granted, requested before, rationale false | `permanentlyDenied` |

`requestPermission` prompts only when the status is `notDetermined` or
`denied`. Otherwise it returns the current status without a prompt.

`openAppSettings` opens `UIApplication.openSettingsURLString` on iOS, and
`Settings.ACTION_APPLICATION_DETAILS_SETTINGS` for the app's package on
Android.

## Events

Every event is a map with a `type`:

| Type | Payload | When |
|---|---|---|
| `frame` | `{"type": "frame", "frame": Frame}` | After each recognition, **including frames with no lines** (Dart uses them for frame-rate diagnostics). |
| `interrupted` | `{"type": "interrupted", "reason": "background" \| "cameraInUse" \| "systemPressure" \| "unknown"}` | The session stopped delivering frames for a while. |
| `resumed` | `{"type": "resumed"}` | Frames are delivered again after an interruption. |
| `error` | `{"type": "error", "code": ErrorCode, "message": String?}` | A fatal session failure. Alternatively call `eventSink.error(code:message:details:)`; Dart treats both the same. |

Dart ignores unknown event types, so new types can be added without breaking
older Dart code.

## Error codes

Method failures are `FlutterError` (iOS) or `result.error(...)` (Android)
with one of these codes:

`permissionDenied`, `permissionRestricted`, `cameraUnavailable`,
`unsupported`, `notStarted`, `invalidImage`, `recognitionFailed`, `unknown`.

Dart maps unknown codes to `unknown`, and a missing implementation to
`unsupported`.

## Session rules

1. **Start.** Dart listens to the event channel before calling `start`.
   Calling `start` on a running session restarts it with the new config; the
   texture id may change.
2. **Frames** are sent only while all of these hold: an event listener
   exists, a session is running, it isn't paused, and it isn't interrupted.
3. **Rate.** Send at most `maxFramesPerSecond` frames per second. Drop camera
   frames that arrive while a recognition is running; never queue them.
4. **Pause** stops recognition but keeps the preview running.
5. **Stop** is idempotent. It stops the camera, turns the torch off,
   releases the texture and clears `FLAG_SECURE`. Detaching the plugin from
   the engine or activity does the same.
6. **Background.** When the app goes to the background, stop delivering
   frames and send `interrupted` with reason `background`. Send `resumed`
   when the session runs again in the foreground. Dart doesn't restart the
   session itself.
7. **Fatal errors.** Send an `error` event, then stop the session as in
   rule 5.
8. **Still images** don't need a session or camera permission. Apply the
   image's EXIF orientation before recognition, and report boxes and image
   size for the upright image.

## Privacy

- Never log recognized text or write frames to disk.
- Only text and boxes cross the channel; camera images never do.
