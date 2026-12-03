import 'package:material_ui/material_ui.dart';

/// A payment card's contact chip, drawn in gold.
class CardChip extends StatelessWidget {
  const CardChip({this.width = 44, super.key});

  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * 0.76),
      painter: const _ChipPainter(),
    ),
  );
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height * 0.2),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF5D98B), Color(0xFFC9A44C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Offset.zero & size),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.05
      ..color = const Color(0x66704F12);
    final w = size.width;
    final h = size.height;
    canvas
      ..drawLine(Offset(0, h / 3), Offset(w * 0.32, h / 3), line)
      ..drawLine(Offset(0, h * 2 / 3), Offset(w * 0.32, h * 2 / 3), line)
      ..drawLine(Offset(w * 0.68, h / 3), Offset(w, h / 3), line)
      ..drawLine(Offset(w * 0.68, h * 2 / 3), Offset(w, h * 2 / 3), line)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(w * 0.32, h * 0.18, w * 0.68, h * 0.82),
          Radius.circular(h * 0.12),
        ),
        line,
      );
  }

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => false;
}
