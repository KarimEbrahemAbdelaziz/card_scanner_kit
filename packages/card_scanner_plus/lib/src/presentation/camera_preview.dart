import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/widgets.dart';

/// The camera texture, upright and covering the available space, cropped
/// evenly on the overflowing sides (like [BoxFit.cover]).
///
/// Lines up with `PreviewGeometry.image` for the same space.
class ScannerCameraPreview extends StatelessWidget {
  /// Shows [preview].
  const ScannerCameraPreview({required this.preview, super.key});

  /// The running camera's preview.
  final ScannerPreview preview;

  @override
  Widget build(BuildContext context) {
    final turned = preview.quarterTurns.isOdd;
    return ExcludeSemantics(
      child: ClipRect(
        child: SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: turned ? preview.height : preview.width,
              height: turned ? preview.width : preview.height,
              child: RotatedBox(
                quarterTurns: preview.quarterTurns,
                child: SizedBox(
                  width: preview.width,
                  height: preview.height,
                  child: Texture(textureId: preview.textureId),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
