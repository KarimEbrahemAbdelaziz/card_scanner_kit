import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'sample_card.dart';

/// Draws a [SampleCard], at any size, from a 1712 × 1080 design (20 pixels per
/// millimetre of an ID-1 card).
class SampleCardPainter extends CustomPainter {
  const SampleCardPainter(this.card);

  final SampleCard card;

  /// The design's size.
  static const designSize = Size(1712, 1080);

  /// Renders [card] as a PNG photo at the design size.
  static Future<Uint8List> render(SampleCard card) async {
    final recorder = ui.PictureRecorder();
    SampleCardPainter(card).paint(ui.Canvas(recorder), designSize);
    final image = await recorder.endRecording().toImage(
      designSize.width.toInt(),
      designSize.height.toInt(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / designSize.width, size.height / designSize.height);
    final bounds = Offset.zero & designSize;
    switch (card.design) {
      case SampleDesign.classic:
        _classic(canvas, bounds);
      case SampleDesign.mada:
        _mada(canvas, bounds);
      case SampleDesign.dark:
        _dark(canvas, bounds);
      case SampleDesign.gold:
        _gold(canvas, bounds);
    }
    canvas.restore();
  }

  void _classic(Canvas canvas, Rect bounds) {
    _background(canvas, bounds, const [Color(0xFF141B5E), Color(0xFF2C3BA6)]);
    _wave(canvas, bounds, const Color(0x1AFFFFFF));
    const ink = Color(0xFFFFFFFF);
    _text(canvas, 'SAMPLE BANK', 120, 100, 52, ink, weight: FontWeight.w700);
    _text(
      canvas,
      'VISA',
      1330,
      80,
      92,
      ink,
      weight: FontWeight.w900,
      italic: true,
    );
    _chip(canvas, const Offset(130, 280));
    _contactless(canvas, const Offset(360, 345), ink);
    _text(canvas, card.groups.join('  '), 120, 520, 104, ink, spacing: 6);
    _text(canvas, 'VALID THRU', 760, 712, 28, ink);
    _text(canvas, card.expiry, 990, 690, 60, ink);
    _text(canvas, card.holderName, 120, 850, 64, ink, spacing: 4);
  }

  void _mada(Canvas canvas, Rect bounds) {
    _background(canvas, bounds, const [Color(0xFFF7F7F5), Color(0xFFE6E8EC)]);
    // Magnetic stripe.
    canvas.drawRect(
      Rect.fromLTWH(0, 70, bounds.width, 150),
      Paint()..color = const Color(0xFF1E1E22),
    );
    const ink = Color(0xFF1B1F2A);
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = ink;
    for (var i = 0; i < card.groups.length; i++) {
      final top = 290.0 + i * 128;
      canvas.drawRRect(
        RRect.fromLTRBR(120, top, 450, top + 112, const Radius.circular(12)),
        border,
      );
      _text(canvas, card.groups[i], 150, top + 6, 88, ink, spacing: 8);
    }
    _text(canvas, card.holderName, 620, 470, 64, ink, spacing: 3);
    _text(canvas, 'EXP', 620, 606, 34, ink);
    _text(canvas, card.expiry, 720, 590, 60, ink);
    _text(
      canvas,
      'mada',
      1300,
      880,
      96,
      const Color(0xFF16815F),
      weight: FontWeight.w900,
    );
  }

  void _dark(Canvas canvas, Rect bounds) {
    _background(canvas, bounds, const [Color(0xFF16161A), Color(0xFF3A3B42)]);
    _wave(canvas, bounds, const Color(0x14FFFFFF));
    const ink = Color(0xFFF2F2F2);
    _text(canvas, 'PLATINUM', 120, 100, 52, ink, weight: FontWeight.w700);
    _chip(canvas, const Offset(1380, 110));
    _text(
      canvas,
      '${card.groups[0]}  ${card.groups[1]}',
      120,
      330,
      104,
      ink,
      spacing: 6,
    );
    _text(
      canvas,
      '${card.groups[2]}  ${card.groups[3]}',
      120,
      480,
      104,
      ink,
      spacing: 6,
    );
    _text(canvas, 'VALID THRU', 120, 712, 28, ink);
    _text(canvas, card.expiry, 350, 690, 60, ink);
    _text(canvas, card.holderName, 120, 850, 64, ink, spacing: 4);
  }

  void _gold(Canvas canvas, Rect bounds) {
    _background(canvas, bounds, const [Color(0xFFE9CF8A), Color(0xFFB68B32)]);
    _wave(canvas, bounds, const Color(0x22FFFFFF));
    const ink = Color(0xFF2B2111);
    _text(canvas, 'SAMPLE GOLD', 120, 100, 52, ink, weight: FontWeight.w700);
    _chip(canvas, const Offset(130, 280));
    _text(canvas, card.groups.join('  '), 120, 520, 100, ink, spacing: 6);
    _text(canvas, 'VALID THRU', 760, 712, 28, ink);
    _text(canvas, card.expiry, 990, 690, 60, ink);
    _text(canvas, card.holderName, 120, 850, 64, ink, spacing: 4);
  }

  static void _background(Canvas canvas, Rect bounds, List<Color> colors) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(64)),
      Paint()
        ..shader = LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
    );
  }

  /// A soft decorative curve across the card.
  static void _wave(Canvas canvas, Rect bounds, Color color) {
    canvas.drawPath(
      Path()
        ..moveTo(bounds.width * 0.45, bounds.height)
        ..quadraticBezierTo(
          bounds.width * 0.8,
          bounds.height * 0.35,
          bounds.width,
          bounds.height * 0.3,
        )
        ..lineTo(bounds.width, bounds.height)
        ..close(),
      Paint()..color = color,
    );
  }

  static void _chip(Canvas canvas, Offset topLeft) {
    final rect = topLeft & const Size(170, 130);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(24)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF5D98B), Color(0xFFC9A44C)],
        ).createShader(rect),
    );
  }

  static void _contactless(Canvas canvas, Offset center, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.85);
    for (var i = 1; i <= 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 18.0 * i),
        -math.pi / 4,
        math.pi / 2,
        false,
        paint,
      );
    }
  }

  static void _text(
    Canvas canvas,
    String text,
    double left,
    double top,
    double size,
    Color color, {
    double spacing = 2,
    FontWeight weight = FontWeight.w500,
    bool italic = false,
  }) {
    TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: weight,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            letterSpacing: spacing,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )
      ..layout()
      ..paint(canvas, Offset(left, top))
      ..dispose();
  }

  @override
  bool shouldRepaint(SampleCardPainter oldDelegate) => oldDelegate.card != card;
}
