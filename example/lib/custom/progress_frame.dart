import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// The custom scanner's card frame: everything outside is dimmed, and the
/// frame's outline fills clockwise as the scan progresses.
class ProgressFrame extends StatelessWidget {
  const ProgressFrame({
    required this.rect,
    required this.progress,
    required this.color,
    super.key,
  });

  final Rect rect;

  /// From 0 to 1.
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: progress),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
    builder: (context, value, _) => CustomPaint(
      size: Size.infinite,
      painter: _ProgressFramePainter(rect: rect, progress: value, color: color),
    ),
  );
}

class _ProgressFramePainter extends CustomPainter {
  _ProgressFramePainter({
    required this.rect,
    required this.progress,
    required this.color,
  });

  final Rect rect;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(rect, const Radius.circular(28));
    canvas
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          Path()..addRRect(frame),
        ),
        Paint()..color = const Color(0xA6000000),
      )
      ..drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0x4DFFFFFF),
      );
    if (progress <= 0) return;
    // Start at the top centre and run clockwise.
    final outline = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..addRRect(frame);
    final metrics = outline.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
    var remaining = total * progress.clamp(0, 1);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final PathMetric metric in metrics) {
      if (remaining <= 0) break;
      final length = remaining.clamp(0, metric.length).toDouble();
      canvas.drawPath(metric.extractPath(0, length), stroke);
      remaining -= length;
    }
  }

  @override
  bool shouldRepaint(_ProgressFramePainter oldDelegate) =>
      oldDelegate.rect != rect ||
      oldDelegate.progress != progress ||
      oldDelegate.color != color;
}
