import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Colours and shapes of the default scanner UI.
///
/// Add it to your app's theme to restyle every scanner, or pass it to a
/// scanner widget to restyle just that one. Unset values keep their
/// defaults, which suit the dark camera background:
///
/// ```dart
/// MaterialApp(
///   theme: ThemeData(
///     extensions: const [CardScannerTheme(guideLockedColor: Colors.amber)],
///   ),
/// );
/// ```
@immutable
class CardScannerTheme extends ThemeExtension<CardScannerTheme>
    with Diagnosticable {
  /// Creates a theme. Unset values use the defaults.
  const CardScannerTheme({
    this.backgroundColor,
    this.scrimColor,
    this.guideColor,
    this.guideLockedColor,
    this.guideBorderColor,
    this.guideRadius,
    this.guideCornerWidth,
    this.hintTextStyle,
    this.hintBackgroundColor,
    this.chipBackgroundColor,
    this.chipForegroundColor,
    this.controlBackgroundColor,
    this.controlForegroundColor,
  });

  /// Behind the camera image, while the camera starts or is off. Default:
  /// black.
  final Color? backgroundColor;

  /// Dims the camera image outside the card frame. Default: 55% black.
  final Color? scrimColor;

  /// The card frame's corners while reading. Default: white.
  final Color? guideColor;

  /// The card frame's corners, and confirmed field chips, once the number is
  /// confirmed. Default: green.
  final Color? guideLockedColor;

  /// The card frame's thin outline. Default: 50% white.
  final Color? guideBorderColor;

  /// The card frame's corner radius. Default: 16.
  final double? guideRadius;

  /// The stroke width of the card frame's corners. Default: 4.
  final double? guideCornerWidth;

  /// The hint under the card frame. Default: the theme's `bodyMedium` in
  /// white.
  final TextStyle? hintTextStyle;

  /// Behind the hint. Default: 60% black.
  final Color? hintBackgroundColor;

  /// Behind field chips that aren't confirmed yet. Default: 60% black.
  final Color? chipBackgroundColor;

  /// Text and icons of field chips that aren't confirmed yet. Default:
  /// white.
  final Color? chipForegroundColor;

  /// Behind the round buttons on the scanner page. Default: 40% black.
  final Color? controlBackgroundColor;

  /// The round buttons' icons on the scanner page. Default: white.
  final Color? controlForegroundColor;

  /// The theme from the nearest `Theme`, or null if it has none.
  static CardScannerTheme? maybeOf(BuildContext context) =>
      Theme.of(context).extension<CardScannerTheme>();

  /// Values from [other] where set, otherwise from this theme.
  CardScannerTheme merge(CardScannerTheme? other) {
    if (other == null) return this;
    return copyWith(
      backgroundColor: other.backgroundColor,
      scrimColor: other.scrimColor,
      guideColor: other.guideColor,
      guideLockedColor: other.guideLockedColor,
      guideBorderColor: other.guideBorderColor,
      guideRadius: other.guideRadius,
      guideCornerWidth: other.guideCornerWidth,
      hintTextStyle:
          hintTextStyle?.merge(other.hintTextStyle) ?? other.hintTextStyle,
      hintBackgroundColor: other.hintBackgroundColor,
      chipBackgroundColor: other.chipBackgroundColor,
      chipForegroundColor: other.chipForegroundColor,
      controlBackgroundColor: other.controlBackgroundColor,
      controlForegroundColor: other.controlForegroundColor,
    );
  }

  @override
  CardScannerTheme copyWith({
    Color? backgroundColor,
    Color? scrimColor,
    Color? guideColor,
    Color? guideLockedColor,
    Color? guideBorderColor,
    double? guideRadius,
    double? guideCornerWidth,
    TextStyle? hintTextStyle,
    Color? hintBackgroundColor,
    Color? chipBackgroundColor,
    Color? chipForegroundColor,
    Color? controlBackgroundColor,
    Color? controlForegroundColor,
  }) => CardScannerTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    scrimColor: scrimColor ?? this.scrimColor,
    guideColor: guideColor ?? this.guideColor,
    guideLockedColor: guideLockedColor ?? this.guideLockedColor,
    guideBorderColor: guideBorderColor ?? this.guideBorderColor,
    guideRadius: guideRadius ?? this.guideRadius,
    guideCornerWidth: guideCornerWidth ?? this.guideCornerWidth,
    hintTextStyle: hintTextStyle ?? this.hintTextStyle,
    hintBackgroundColor: hintBackgroundColor ?? this.hintBackgroundColor,
    chipBackgroundColor: chipBackgroundColor ?? this.chipBackgroundColor,
    chipForegroundColor: chipForegroundColor ?? this.chipForegroundColor,
    controlBackgroundColor:
        controlBackgroundColor ?? this.controlBackgroundColor,
    controlForegroundColor:
        controlForegroundColor ?? this.controlForegroundColor,
  );

  @override
  CardScannerTheme lerp(CardScannerTheme? other, double t) {
    if (other == null) return this;
    return CardScannerTheme(
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t),
      scrimColor: Color.lerp(scrimColor, other.scrimColor, t),
      guideColor: Color.lerp(guideColor, other.guideColor, t),
      guideLockedColor: Color.lerp(guideLockedColor, other.guideLockedColor, t),
      guideBorderColor: Color.lerp(guideBorderColor, other.guideBorderColor, t),
      guideRadius: lerpDouble(guideRadius, other.guideRadius, t),
      guideCornerWidth: lerpDouble(guideCornerWidth, other.guideCornerWidth, t),
      hintTextStyle: TextStyle.lerp(hintTextStyle, other.hintTextStyle, t),
      hintBackgroundColor: Color.lerp(
        hintBackgroundColor,
        other.hintBackgroundColor,
        t,
      ),
      chipBackgroundColor: Color.lerp(
        chipBackgroundColor,
        other.chipBackgroundColor,
        t,
      ),
      chipForegroundColor: Color.lerp(
        chipForegroundColor,
        other.chipForegroundColor,
        t,
      ),
      controlBackgroundColor: Color.lerp(
        controlBackgroundColor,
        other.controlBackgroundColor,
        t,
      ),
      controlForegroundColor: Color.lerp(
        controlForegroundColor,
        other.controlForegroundColor,
        t,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CardScannerTheme &&
      other.backgroundColor == backgroundColor &&
      other.scrimColor == scrimColor &&
      other.guideColor == guideColor &&
      other.guideLockedColor == guideLockedColor &&
      other.guideBorderColor == guideBorderColor &&
      other.guideRadius == guideRadius &&
      other.guideCornerWidth == guideCornerWidth &&
      other.hintTextStyle == hintTextStyle &&
      other.hintBackgroundColor == hintBackgroundColor &&
      other.chipBackgroundColor == chipBackgroundColor &&
      other.chipForegroundColor == chipForegroundColor &&
      other.controlBackgroundColor == controlBackgroundColor &&
      other.controlForegroundColor == controlForegroundColor;

  @override
  int get hashCode => Object.hash(
    backgroundColor,
    scrimColor,
    guideColor,
    guideLockedColor,
    guideBorderColor,
    guideRadius,
    guideCornerWidth,
    hintTextStyle,
    hintBackgroundColor,
    chipBackgroundColor,
    chipForegroundColor,
    controlBackgroundColor,
    controlForegroundColor,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('backgroundColor', backgroundColor))
      ..add(ColorProperty('scrimColor', scrimColor))
      ..add(ColorProperty('guideColor', guideColor))
      ..add(ColorProperty('guideLockedColor', guideLockedColor))
      ..add(ColorProperty('guideBorderColor', guideBorderColor))
      ..add(DoubleProperty('guideRadius', guideRadius))
      ..add(DoubleProperty('guideCornerWidth', guideCornerWidth))
      ..add(DiagnosticsProperty<TextStyle>('hintTextStyle', hintTextStyle))
      ..add(ColorProperty('hintBackgroundColor', hintBackgroundColor))
      ..add(ColorProperty('chipBackgroundColor', chipBackgroundColor))
      ..add(ColorProperty('chipForegroundColor', chipForegroundColor))
      ..add(ColorProperty('controlBackgroundColor', controlBackgroundColor))
      ..add(ColorProperty('controlForegroundColor', controlForegroundColor));
  }
}

/// A [CardScannerTheme] with every value resolved: the widget's own theme,
/// then the app theme's extension, then the defaults.
@immutable
final class ResolvedCardScannerTheme {
  /// Resolves the theme for [context], with [override] taking precedence.
  factory ResolvedCardScannerTheme.of(
    BuildContext context, [
    CardScannerTheme? override,
  ]) {
    final theme = Theme.of(context);
    final custom =
        (theme.extension<CardScannerTheme>() ?? const CardScannerTheme()).merge(
          override,
        );
    const white = Color(0xFFFFFFFF);
    return ResolvedCardScannerTheme._(
      backgroundColor: custom.backgroundColor ?? const Color(0xFF000000),
      scrimColor: custom.scrimColor ?? const Color(0x8C000000),
      guideColor: custom.guideColor ?? white,
      guideLockedColor: custom.guideLockedColor ?? const Color(0xFF34D399),
      guideBorderColor: custom.guideBorderColor ?? const Color(0x80FFFFFF),
      guideRadius: custom.guideRadius ?? 16,
      guideCornerWidth: custom.guideCornerWidth ?? 4,
      hintTextStyle: (theme.textTheme.bodyMedium ?? const TextStyle())
          .copyWith(color: white, fontWeight: FontWeight.w500)
          .merge(custom.hintTextStyle),
      hintBackgroundColor:
          custom.hintBackgroundColor ?? const Color(0x99000000),
      chipBackgroundColor:
          custom.chipBackgroundColor ?? const Color(0x99000000),
      chipForegroundColor: custom.chipForegroundColor ?? white,
      controlBackgroundColor:
          custom.controlBackgroundColor ?? const Color(0x66000000),
      controlForegroundColor: custom.controlForegroundColor ?? white,
    );
  }

  const ResolvedCardScannerTheme._({
    required this.backgroundColor,
    required this.scrimColor,
    required this.guideColor,
    required this.guideLockedColor,
    required this.guideBorderColor,
    required this.guideRadius,
    required this.guideCornerWidth,
    required this.hintTextStyle,
    required this.hintBackgroundColor,
    required this.chipBackgroundColor,
    required this.chipForegroundColor,
    required this.controlBackgroundColor,
    required this.controlForegroundColor,
  });

  /// See [CardScannerTheme.backgroundColor].
  final Color backgroundColor;

  /// See [CardScannerTheme.scrimColor].
  final Color scrimColor;

  /// See [CardScannerTheme.guideColor].
  final Color guideColor;

  /// See [CardScannerTheme.guideLockedColor].
  final Color guideLockedColor;

  /// See [CardScannerTheme.guideBorderColor].
  final Color guideBorderColor;

  /// See [CardScannerTheme.guideRadius].
  final double guideRadius;

  /// See [CardScannerTheme.guideCornerWidth].
  final double guideCornerWidth;

  /// See [CardScannerTheme.hintTextStyle].
  final TextStyle hintTextStyle;

  /// See [CardScannerTheme.hintBackgroundColor].
  final Color hintBackgroundColor;

  /// See [CardScannerTheme.chipBackgroundColor].
  final Color chipBackgroundColor;

  /// See [CardScannerTheme.chipForegroundColor].
  final Color chipForegroundColor;

  /// See [CardScannerTheme.controlBackgroundColor].
  final Color controlBackgroundColor;

  /// See [CardScannerTheme.controlForegroundColor].
  final Color controlForegroundColor;

  @override
  bool operator ==(Object other) =>
      other is ResolvedCardScannerTheme &&
      other.backgroundColor == backgroundColor &&
      other.scrimColor == scrimColor &&
      other.guideColor == guideColor &&
      other.guideLockedColor == guideLockedColor &&
      other.guideBorderColor == guideBorderColor &&
      other.guideRadius == guideRadius &&
      other.guideCornerWidth == guideCornerWidth &&
      other.hintTextStyle == hintTextStyle &&
      other.hintBackgroundColor == hintBackgroundColor &&
      other.chipBackgroundColor == chipBackgroundColor &&
      other.chipForegroundColor == chipForegroundColor &&
      other.controlBackgroundColor == controlBackgroundColor &&
      other.controlForegroundColor == controlForegroundColor;

  @override
  int get hashCode => Object.hash(
    backgroundColor,
    scrimColor,
    guideColor,
    guideLockedColor,
    guideBorderColor,
    guideRadius,
    guideCornerWidth,
    hintTextStyle,
    hintBackgroundColor,
    chipBackgroundColor,
    chipForegroundColor,
    controlBackgroundColor,
    controlForegroundColor,
  );

  /// Text and icons on a confirmed field chip, readable on
  /// [guideLockedColor].
  Color get chipLockedForegroundColor =>
      ThemeData.estimateBrightnessForColor(guideLockedColor) == Brightness.dark
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF0B1F17);
}
