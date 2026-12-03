import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

/// Debug switches for the live scan page. Every overlay is off by default,
/// so scanning looks exactly like the library's default UI.
final class DebugOptions {
  const DebugOptions({
    this.showFields = false,
    this.showLines = false,
    this.showText = false,
    this.revealDigits = false,
  });

  /// Highlight what the parser picked in the latest frame: the number
  /// groups, the expiry and the name.
  final bool showFields;

  /// Outline every recognized line.
  final bool showLines;

  /// Print the recognized text above each line.
  final bool showText;

  /// Show the number unmasked in the panel while scanning.
  final bool revealDigits;

  DebugOptions copyWith({
    bool? showFields,
    bool? showLines,
    bool? showText,
    bool? revealDigits,
  }) => DebugOptions(
    showFields: showFields ?? this.showFields,
    showLines: showLines ?? this.showLines,
    showText: showText ?? this.showText,
    revealDigits: revealDigits ?? this.revealDigits,
  );
}

/// Paints what the recognizer and the parser found in the latest frame. The
/// library's overlay draws the card frame underneath.
class DebugOverlayPainter extends CustomPainter {
  DebugOverlayPainter({
    required this.geometry,
    required this.step,
    required this.options,
  });

  final PreviewGeometry geometry;
  final ScanStep step;
  final DebugOptions options;

  static const numberColor = Color(0xFF22D3EE);
  static const expiryColor = Color(0xFFFBBF24);
  static const nameColor = Color(0xFFA78BFA);

  @override
  void paint(Canvas canvas, Size size) {
    if (options.showLines) _paintLines(canvas);
    if (options.showFields) {
      _paintLinks(canvas);
      _paintField(canvas, step.result.number?.boxes, numberColor);
      _paintField(canvas, step.result.expiry?.boxes, expiryColor);
      _paintField(canvas, step.result.holderName?.boxes, nameColor);
    }
  }

  void _paintLines(Canvas canvas) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.6);
    for (final line in step.lines) {
      final rect = geometry.fromNormalized(line.box);
      canvas.drawRect(rect, stroke);
      if (options.showText) {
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

  /// Joins the number's groups in reading order and labels the layout the
  /// parser found, to show how the groups were linked.
  void _paintLinks(Canvas canvas) {
    final number = step.result.number;
    if (number == null || number.boxes.isEmpty) return;
    final centers = [
      for (final box in number.boxes) geometry.fromNormalized(box).center,
    ];
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = numberColor.withValues(alpha: 0.9);
    for (var i = 1; i < centers.length; i++) {
      canvas.drawLine(centers[i - 1], centers[i], line);
    }
    for (final center in centers) {
      canvas.drawCircle(center, 4, Paint()..color = numberColor);
    }
    final first = geometry.fromNormalized(number.boxes.first);
    final label = TextPainter(
      text: TextSpan(
        text: ' ${number.layout.name} · ${number.boxes.length} groups ',
        style: const TextStyle(
          color: Colors.black,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          backgroundColor: numberColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label
      ..paint(canvas, first.topLeft - Offset(0, label.height + 4))
      ..dispose();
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

  @override
  bool shouldRepaint(DebugOverlayPainter oldDelegate) =>
      oldDelegate.step != step ||
      oldDelegate.geometry != geometry ||
      oldDelegate.options.showFields != options.showFields ||
      oldDelegate.options.showLines != options.showLines ||
      oldDelegate.options.showText != options.showText;
}
