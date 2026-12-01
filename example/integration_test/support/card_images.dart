import 'dart:typed_data';
import 'dart:ui' as ui;

/// Draws synthetic cards as PNG images, for scanning photos on a device.
///
/// Only well-known test numbers appear here, never real card data. The
/// cards are ID-1 shaped at 20 pixels per millimetre and use the platform's
/// default font.
abstract final class CardImages {
  static const _width = 1712.0;
  static const _height = 1080.0;
  static const _ink = ui.Color(0xFF111827);

  /// A card front with the number on one row.
  static Future<Uint8List> row({
    required String number,
    String expiry = '08/29',
    String name = 'JANE DOE',
  }) => _render((canvas) {
    _text(
      canvas,
      'SAMPLE BANK',
      120,
      110,
      size: 52,
      weight: ui.FontWeight.w700,
    );
    _text(canvas, number, 120, 470, size: 104, spacing: 6);
    _text(canvas, 'VALID THRU', 760, 660, size: 30);
    _text(canvas, expiry, 1010, 640, size: 60);
    _text(canvas, name, 120, 830, size: 64);
  });

  /// A card back with four stacked groups, each in a box, the name on the
  /// right, as on the back of Mada cards. The groups sit about one digit
  /// height apart, like the real card the core fixtures were measured from.
  static Future<Uint8List> column({
    required List<String> groups,
    String expiry = '08/29',
    String name = 'JANE DOE',
  }) => _render((canvas) {
    final border = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = _ink;
    // Boxes hug the digits and nearly touch, as on real cards.
    for (var i = 0; i < groups.length; i++) {
      final top = 230.0 + i * 128;
      canvas.drawRRect(
        ui.RRect.fromLTRBR(
          120,
          top,
          450,
          top + 112,
          const ui.Radius.circular(12),
        ),
        border,
      );
      _text(canvas, groups[i], 150, top + 6, size: 88, spacing: 8);
    }
    _text(canvas, name, 620, 460, size: 64);
    _text(canvas, 'EXP', 620, 600, size: 34);
    _text(canvas, expiry, 720, 584, size: 60);
  });

  /// A card with the number in two rows of two groups.
  static Future<Uint8List> grid({
    required List<String> groups,
    String expiry = '08/29',
    String name = 'JANE DOE',
  }) => _render((canvas) {
    _text(
      canvas,
      '${groups[0]}  ${groups[1]}',
      120,
      330,
      size: 104,
      spacing: 6,
    );
    _text(
      canvas,
      '${groups[2]}  ${groups[3]}',
      120,
      480,
      size: 104,
      spacing: 6,
    );
    _text(canvas, 'VALID THRU', 120, 700, size: 30);
    _text(canvas, expiry, 380, 680, size: 60);
    _text(canvas, name, 120, 840, size: 64);
  });

  /// Text that isn't a card.
  static Future<Uint8List> noCard() => _render((canvas) {
    _text(canvas, 'HELLO WORLD', 200, 400, size: 120);
    _text(canvas, 'Nothing to see here', 200, 600, size: 60);
  });

  static Future<Uint8List> _render(void Function(ui.Canvas canvas) draw) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..drawRect(
        const ui.Rect.fromLTWH(0, 0, _width, _height),
        ui.Paint()..color = const ui.Color(0xFFF4F4F5),
      );
    draw(canvas);
    final image = await recorder.endRecording().toImage(
      _width.toInt(),
      _height.toInt(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  static void _text(
    ui.Canvas canvas,
    String text,
    double left,
    double top, {
    required double size,
    double spacing = 2,
    ui.FontWeight weight = ui.FontWeight.w500,
  }) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(maxLines: 1))
      ..pushStyle(
        ui.TextStyle(
          color: _ink,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      )
      ..addText(text);
    final paragraph = builder.build()
      ..layout(const ui.ParagraphConstraints(width: _width));
    canvas.drawParagraph(paragraph, ui.Offset(left, top));
  }
}
