import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/material.dart';

/// The camera texture, upright and covering the available space.
class CameraPreviewBox extends StatelessWidget {
  const CameraPreviewBox({required this.preview, super.key});

  final ScannerPreview preview;

  @override
  Widget build(BuildContext context) {
    final turned = preview.quarterTurns.isOdd;
    return ClipRect(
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
    );
  }
}
