import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../result/card_chip.dart';

/// The home screen's illustration: a card inside scanner corners.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.8,
        child: CustomPaint(
          painter: _CornersPainter(color: colors.primary),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 22),
            child: Center(
              child: Transform.rotate(
                angle: -0.05,
                child: AspectRatio(
                  aspectRatio: PreviewGeometry.cardAspectRatio,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [colors.primary, colors.tertiary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: 0.35),
                          blurRadius: 30,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CardChip(width: 38),
                              const Spacer(),
                              Icon(
                                Icons.contactless_rounded,
                                color: colors.onPrimary.withValues(alpha: 0.8),
                              ),
                            ],
                          ),
                          const Spacer(),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '•••• •••• •••• 4242',
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: colors.onPrimary,
                                letterSpacing: 2,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'JANE DOE',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colors.onPrimary,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '08/29',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colors.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CornersPainter extends CustomPainter {
  const _CornersPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    const arm = 34.0;
    final r = Offset.zero & size;
    for (final (corner, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      final start = corner + const Offset(2.5, 2.5).scale(dx, dy);
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy + arm * dy)
          ..lineTo(start.dx, start.dy)
          ..lineTo(start.dx + arm * dx, start.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => oldDelegate.color != color;
}
