# Changelog

## 1.0.0 (2026-12-01)

First public release. Android 7.0+ (API 24).

- CameraX 1.7 preview into a Flutter `SurfaceProducer` texture, upright with
  Impeller (`quarterTurns`) and with `SurfaceTexture`.
- Rate-limited `ImageAnalysis` with the bundled ML Kit Latin text
  recognizer, cropped to the region of interest and rotated upright. The
  frame buffer is reused between frames.
- Close-focus zoom, as on iOS: the camera zooms in (at most 3×) when the lens
  can't focus on a card held to fill the preview.
- Torch, focus and exposure on the region of interest, pause, and the
  protocol's permission states.
- Background and "camera in use" interruptions; fatal camera errors stop
  the session with an `error` event.
- `FLAG_SECURE` while scanning when asked.
- Still images with EXIF orientation.
- Consumer R8 rules that keep ML Kit's reflectively created components, so
  text recognition works in shrunk release builds.
- Declares the `CAMERA` permission and an optional camera feature.
- JVM unit tests for the pure logic.
