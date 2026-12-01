# card_scanner_plus_android

The Android implementation of [`card_scanner_plus`](../card_scanner_plus).

> Status: scaffold only (milestone 0). The plugin registers but does nothing
> yet. The camera and ML Kit pipeline land in milestone 5.

## Requirements

- Android 7.0 (API 24) or newer. Compiles against API 36.
- The `CAMERA` permission is declared by the plugin and requested at runtime.

## Design

| Concern | Approach |
|---|---|
| Camera | CameraX `Preview` rendered into a Flutter `SurfaceProducer` texture |
| Analysis | CameraX `ImageAnalysis` with `STRATEGY_KEEP_ONLY_LATEST` |
| Text recognition | ML Kit `text-recognition` with the model bundled: works offline, with no Play Services download |
| Output | Results are split into individual lines with boxes rotated upright, so the Dart parser receives the same shape of input as on iOS |

## License

MIT. See [LICENSE](../../LICENSE).
