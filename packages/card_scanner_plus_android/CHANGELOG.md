# Changelog

## 0.1.0-dev

- **Milestone 5: the Android implementation.**
  - CameraX 1.7 preview into a Flutter `SurfaceProducer` texture, upright
    with Impeller (`quarterTurns`) and with `SurfaceTexture`.
  - Rate-limited `ImageAnalysis` with the bundled ML Kit Latin text
    recognizer, cropped to the region of interest and rotated upright.
  - Torch, focus and exposure on the region of interest, pause, and the
    protocol's permission states.
  - Background and "camera in use" interruptions; fatal camera errors stop
    the session with an `error` event.
  - `FLAG_SECURE` while scanning when asked.
  - Still images with EXIF orientation.
  - Declares the `CAMERA` permission and an optional camera feature.
  - JVM unit tests for the pure logic.
- **Milestone 0:** package scaffold.
