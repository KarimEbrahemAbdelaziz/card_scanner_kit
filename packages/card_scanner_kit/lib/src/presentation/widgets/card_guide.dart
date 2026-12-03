import 'package:material_ui/material_ui.dart';

import '../card_scanner_theme.dart';

/// The card frame: dims everything outside [rect] and draws its outline
/// and corners.
///
/// [emphasis] animates from 0 (searching) through 0.5 (a number is seen)
/// to 1 (the number is confirmed): the corners grow and turn
/// [ResolvedCardScannerTheme.guideLockedColor].
class AnimatedCardGuide extends StatelessWidget {
  /// Creates the guide.
  const AnimatedCardGuide({
    required this.rect,
    required this.emphasis,
    required this.theme,
    this.semanticLabel,
    super.key,
  });

  /// The frame, in the coordinates of the space this widget fills.
  final Rect rect;

  /// From 0 to 1; see the class description.
  final double emphasis;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  /// What screen readers call the frame.
  final String? semanticLabel;

  /// How long a change of [emphasis] animates.
  static const duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: emphasis),
      duration: animate ? duration : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: CardGuidePainter(rect: rect, emphasis: value, theme: theme),
        child: child,
      ),
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: rect,
            child: Semantics(
              label: semanticLabel,
              container: semanticLabel != null,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints [AnimatedCardGuide].
class CardGuidePainter extends CustomPainter {
  /// Creates the painter.
  CardGuidePainter({
    required this.rect,
    required this.emphasis,
    required this.theme,
  });

  /// The frame.
  final Rect rect;

  /// From 0 to 1; see [AnimatedCardGuide.emphasis].
  final double emphasis;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      rect,
      Radius.circular(theme.guideRadius),
    );
    canvas
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          Path()..addRRect(frame),
        ),
        Paint()..color = theme.scrimColor,
      )
      ..drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = theme.guideBorderColor,
      );
    _paintCorners(canvas, frame);
  }

  void _paintCorners(Canvas canvas, RRect frame) {
    final locked = ((emphasis - 0.5) * 2).clamp(0.0, 1.0);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = theme.guideCornerWidth
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(theme.guideColor, theme.guideLockedColor, locked)!;
    final r = frame.outerRect;
    final radius = theme.guideRadius.clamp(0.0, r.shortestSide / 2);
    // The straight part of each corner, after its rounded arc.
    final reach = (22 + 14 * emphasis).clamp(0.0, r.shortestSide / 2 - radius);
    final arc = Radius.circular(radius);
    canvas
      ..drawPath(
        Path()
          ..moveTo(r.left, r.top + radius + reach)
          ..lineTo(r.left, r.top + radius)
          ..arcToPoint(Offset(r.left + radius, r.top), radius: arc)
          ..lineTo(r.left + radius + reach, r.top),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(r.right - radius - reach, r.top)
          ..lineTo(r.right - radius, r.top)
          ..arcToPoint(Offset(r.right, r.top + radius), radius: arc)
          ..lineTo(r.right, r.top + radius + reach),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(r.right, r.bottom - radius - reach)
          ..lineTo(r.right, r.bottom - radius)
          ..arcToPoint(Offset(r.right - radius, r.bottom), radius: arc)
          ..lineTo(r.right - radius - reach, r.bottom),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(r.left + radius + reach, r.bottom)
          ..lineTo(r.left + radius, r.bottom)
          ..arcToPoint(Offset(r.left, r.bottom - radius), radius: arc)
          ..lineTo(r.left, r.bottom - radius - reach),
        paint,
      );
  }

  @override
  bool shouldRepaint(CardGuidePainter oldDelegate) =>
      oldDelegate.rect != rect ||
      oldDelegate.emphasis != emphasis ||
      oldDelegate.theme != theme;
}
