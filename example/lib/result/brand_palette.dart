import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

/// Colours for drawing a card of a given network. Inspired by each network's
/// typical card colours; no logos are used.
@immutable
final class BrandPalette {
  const BrandPalette(this.colors, {this.foreground = Colors.white});

  /// The palette for [brand], falling back to the app's colours.
  factory BrandPalette.of(
    CardBrand brand,
    ColorScheme scheme,
  ) => switch (brand.id) {
    'visa' => const BrandPalette([Color(0xFF141B5E), Color(0xFF2C3BA6)]),
    'mastercard' => const BrandPalette([Color(0xFF1B1B1F), Color(0xFF45464F)]),
    'amex' => const BrandPalette([Color(0xFF0A5C7A), Color(0xFF2E9CC4)]),
    'mada' => const BrandPalette([Color(0xFF0B5D4B), Color(0xFF1E8A9C)]),
    'unionpay' => const BrandPalette([Color(0xFF7A0E20), Color(0xFF1B4F8A)]),
    'discover' => const BrandPalette([Color(0xFF8A3A0B), Color(0xFFE07A1F)]),
    'jcb' => const BrandPalette([Color(0xFF0B4A8A), Color(0xFF1C8A4E)]),
    _ => BrandPalette([
      scheme.primary,
      scheme.tertiary,
    ], foreground: scheme.onPrimary),
  };

  /// The card's gradient, from top left to bottom right.
  final List<Color> colors;

  /// Text and icons on the card.
  final Color foreground;

  LinearGradient get gradient => LinearGradient(
    colors: colors,
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
