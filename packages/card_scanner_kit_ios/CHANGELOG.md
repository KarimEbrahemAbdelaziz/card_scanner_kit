# Changelog

## 1.0.0 (2026-12-01)

First public release. iOS 15.1+.

- Method and event channel handlers for the v1 protocol.
- `AVCaptureSession` rendering into a `FlutterTexture`, with near-range
  autofocus, focus and exposure at the region of interest, a close-focus
  zoom, and the torch.
- Vision text recognition with language correction off, the region of
  interest, frame-rate capping, and the fast level when the device runs hot.
- Interruption, resume and runtime-error events.
- Still-image recognition with EXIF orientation.
- Privacy manifest: no tracking, no collected data, no required-reason APIs.
- CocoaPods spec and Swift package; XCTests in the example app.
