import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/material.dart';

import 'camera_preview_box.dart';
import 'preview_geometry.dart';
import 'scan_overlay_painter.dart';
import 'scan_panel.dart';

/// The running scanner: camera preview, overlay, hint and the bottom panel.
class ScannerStage extends StatelessWidget {
  const ScannerStage({
    required this.preview,
    required this.progress,
    required this.options,
    required this.onOptionsChanged,
    required this.onReset,
    required this.onRegionOfInterest,
    this.step,
    this.interrupted = false,
    this.framesPerSecond,
    super.key,
  });

  final ScannerPreview preview;
  final ScanProgress progress;
  final ScanStep? step;
  final ScanOptions options;
  final bool interrupted;
  final double? framesPerSecond;
  final ValueChanged<ScanOptions> onOptionsChanged;
  final VoidCallback onReset;

  /// Reports the region to recognize text in after each layout; null means
  /// the whole image.
  final ValueChanged<NormalizedBox?> onRegionOfInterest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final geometry = PreviewGeometry(
                viewport: constraints.biggest,
                aspectRatio: preview.displayAspectRatio,
              );
              final guide = geometry.guide(portrait: options.portraitCard);
              onRegionOfInterest(
                options.fullFrame ? null : geometry.regionOfInterest(guide),
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreviewBox(preview: preview),
                  CustomPaint(
                    painter: ScanOverlayPainter(
                      geometry: geometry,
                      guide: guide,
                      accent: theme.colorScheme.primary,
                      locked: progress.number.isLocked,
                      step: step,
                      showFields: options.showFields,
                      showLines: options.showLines,
                      showText: options.showText,
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    top: guide.bottom + 16,
                    child: Text(
                      _hint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        ScanPanel(
          progress: progress,
          options: options,
          onOptionsChanged: onOptionsChanged,
          onReset: onReset,
          framesPerSecond: framesPerSecond,
          recognitionTime: step?.frame.recognitionTime,
          lineCount: step?.lines.length,
        ),
      ],
    );
  }

  String get _hint {
    if (interrupted) return 'Camera paused';
    if (progress.number.isLocked) {
      return 'Number read. Hold still for the rest…';
    }
    if (progress.number.isDetected) return 'Hold still…';
    return options.portraitCard
        ? 'Fit the vertical card inside the frame'
        : 'Fit the card inside the frame';
  }
}
