import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:flutter/material.dart';

import 'preview_geometry.dart';

/// Paints the card guide and, for debugging, what the recognizer and the
/// parser found in the latest frame.
class ScanOverlayPainter extends CustomPainter {
  ScanOverlayPainter({
    required this.geometry,
    required this.guide,
    required this.accent,
    required this.locked,
    this.step,
    this.showFields = false,
    this.showLines = false,
    this.showText = false,
  });

  final PreviewGeometry geometry;
  final Rect guide;
  final Color accent;

  /// Whether the number has locked; the guide turns green.
  final bool locked;

  final ScanStep? step;

  /// Highlight the number groups, expiry and name the parser picked.
  final bool showFields;

  /// Outline every recognized line.
  final bool showLines;
  final bool showText;

  static const _numberColor = Color(0xFF22D3EE);
  static const _expiryColor = Color(0xFFFBBF24);
  static const _nameColor = Color(0xFFA78BFA);
  static const _lockedColor = Color(0xFF34D399);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(guide, const Radius.circular(18));

    // Dim everything outside the guide.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(frame),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    final step = this.step;
    if (step != null) {
      if (showLines) _paintLines(canvas, step);
      if (showFields) {
        _paintField(canvas, step.result.number?.boxes, _numberColor);
        _paintField(canvas, step.result.expiry?.boxes, _expiryColor);
        _paintField(canvas, step.result.holderName?.boxes, _nameColor);
      }
    }

    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    _paintCorners(canvas, frame, locked ? _lockedColor : accent);
  }

  void _paintLines(Canvas canvas, ScanStep step) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.6);
    for (final line in step.lines) {
      final rect = geometry.fromNormalized(line.box);
      canvas.drawRect(rect, stroke);
      if (showText) {
        final painter = TextPainter(
          text: TextSpan(
            text: line.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              backgroundColor: Color(0x99000000),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 260);
        painter.paint(canvas, rect.topLeft - Offset(0, painter.height + 1));
      }
    }
  }

  void _paintField(Canvas canvas, List<NormalizedRect>? boxes, Color color) {
    if (boxes == null) return;
    for (final box in boxes) {
      final rect = RRect.fromRectAndRadius(
        geometry.fromNormalized(box).inflate(2),
        const Radius.circular(4),
      );
      canvas
        ..drawRRect(rect, Paint()..color = color.withValues(alpha: 0.22))
        ..drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color,
        );
    }
  }

  void _paintCorners(Canvas canvas, RRect frame, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    const length = 28.0;
    final r = frame.outerRect;
    final corners = <(Offset, Offset, Offset)>[
      (
        r.topLeft + const Offset(0, length),
        r.topLeft,
        r.topLeft + const Offset(length, 0),
      ),
      (
        r.topRight - const Offset(length, 0),
        r.topRight,
        r.topRight + const Offset(0, length),
      ),
      (
        r.bottomRight - const Offset(0, length),
        r.bottomRight,
        r.bottomRight - const Offset(length, 0),
      ),
      (
        r.bottomLeft + const Offset(length, 0),
        r.bottomLeft,
        r.bottomLeft - const Offset(0, length),
      ),
    ];
    for (final (start, corner, end) in corners) {
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(end.dx, end.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(ScanOverlayPainter oldDelegate) =>
      oldDelegate.step != step ||
      oldDelegate.guide != guide ||
      oldDelegate.locked != locked ||
      oldDelegate.accent != accent ||
      oldDelegate.showFields != showFields ||
      oldDelegate.showLines != showLines ||
      oldDelegate.showText != showText ||
      oldDelegate.geometry.image != geometry.image;
}
