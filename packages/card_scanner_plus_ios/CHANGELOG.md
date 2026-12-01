# Changelog

## 0.1.0-dev

- **Milestone 3: camera and text recognition.**
  - Method and event channel handlers for the v1 protocol.
  - `AVCaptureSession` pipeline rendering into a `FlutterTexture`, with
    near-range autofocus, focus and exposure at the region of interest, a
    close-focus zoom, and the torch.
  - Vision text recognition with language correction off, the region of
    interest, frame-rate capping, and a fast fallback when hot.
  - Interruption, resume and runtime-error events.
  - Still-image recognition with EXIF orientation.
  - XCTests in the example app.
- **Milestone 0:** package scaffold.
