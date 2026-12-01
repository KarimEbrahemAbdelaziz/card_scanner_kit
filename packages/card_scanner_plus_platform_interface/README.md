# card_scanner_plus_platform_interface

The contract between `card_scanner_plus` and its native implementations.

> Status: scaffold only (milestone 0). The interface and Pigeon messages land in
> milestone 2.

## What a platform implementation provides

- Camera permission: check and request.
- Start and stop a camera session that renders into a Flutter `Texture`.
- Torch control, pausing, and the region of interest (the card frame).
- A stream of recognized text frames. Each line has its text, a bounding box
  normalized to an upright frame, and a confidence value.
- Text recognition for a still image.

Native code reports text only. All card parsing happens in Dart in
[`card_scanner_plus_core`](../card_scanner_plus_core).

Messages are generated with [Pigeon](https://pub.dev/packages/pigeon) for
type-safe Swift and Kotlin bindings.

## Implementations

| Platform | Package |
|---|---|
| iOS 15.1+ | [`card_scanner_plus_ios`](../card_scanner_plus_ios) |
| Android 7.0+ (API 24) | [`card_scanner_plus_android`](../card_scanner_plus_android) |

Tests can replace `CardScannerPlatform.instance` with a fake that replays
recorded frames.

## License

MIT. See [LICENSE](../../LICENSE).
