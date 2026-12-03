import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'debug_overlay_painter.dart';

/// The library's default overlay, plus the debug boxes of the latest frame.
class DebugOverlay extends StatelessWidget {
  const DebugOverlay({
    required this.controller,
    required this.state,
    required this.cardRect,
    required this.options,
    super.key,
  });

  final CardScannerController controller;
  final CardScanState state;
  final Rect cardRect;
  final DebugOptions options;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The bottom panel shows the fields, so the chips are hidden.
        CardScannerOverlay(
          controller: controller,
          cardRect: cardRect,
          showFields: false,
        ),
        if (state case CardScanScanning(:final preview, :final lastStep?))
          LayoutBuilder(
            builder: (context, constraints) => CustomPaint(
              size: constraints.biggest,
              painter: DebugOverlayPainter(
                geometry: PreviewGeometry(
                  viewport: constraints.biggest,
                  aspectRatio: preview.displayAspectRatio,
                ),
                step: lastStep,
                options: options,
              ),
            ),
          ),
      ],
    );
  }
}
