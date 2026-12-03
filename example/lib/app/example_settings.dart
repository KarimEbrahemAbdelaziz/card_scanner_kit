import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

/// How long the scanner may run before it gives up.
enum ScanTimeout {
  off(null, 'Off'),
  short(Duration(seconds: 15), '15 s'),
  medium(Duration(seconds: 30), '30 s'),
  long(Duration(seconds: 60), '60 s');

  const ScanTimeout(this.duration, this.label);

  final Duration? duration;
  final String label;
}

/// The example's settings. They live in memory only: nothing is saved, and
/// they reset when the app restarts.
@immutable
final class ExampleSettings {
  const ExampleSettings({
    this.requireExpiry = false,
    this.requireName = false,
    this.validation = CardValidation.strict,
    this.timeout = ScanTimeout.off,
    this.acceptExpired = true,
    this.cardOrientation = CardOrientation.landscape,
    this.restrictToGuide = true,
    this.resolution = CameraResolution.high,
    this.haptics = true,
    this.themeMode = ThemeMode.system,
    this.brandedScanner = false,
  });

  /// Whether the expiry date must be read, not just waited for.
  final bool requireExpiry;

  /// Whether the cardholder name must be read, not just waited for.
  final bool requireName;

  final CardValidation validation;
  final ScanTimeout timeout;
  final bool acceptExpired;
  final CardOrientation cardOrientation;

  /// Read text only around the card frame, or in the whole image.
  final bool restrictToGuide;
  final CameraResolution resolution;
  final bool haptics;
  final ThemeMode themeMode;

  /// Style the library's scanner with the app's colours.
  final bool brandedScanner;

  /// The scan options these settings describe.
  CardScanOptions toScanOptions() {
    final required = {
      CardField.number,
      if (requireExpiry) CardField.expiry,
      if (requireName) CardField.holderName,
    };
    return CardScanOptions(
      requiredFields: required,
      optionalFields: {
        CardField.expiry,
        CardField.holderName,
      }.difference(required),
      validation: validation,
      timeout: timeout.duration,
      acceptExpired: acceptExpired,
      cardOrientation: cardOrientation,
      restrictToGuide: restrictToGuide,
      resolution: resolution,
      haptics: haptics,
    );
  }

  /// The scanner theme for [scheme]: the library's defaults, or the app's
  /// colours when [brandedScanner] is on.
  ///
  /// The scanner draws white text over the camera, so it uses the "fixed"
  /// tones, which stay dark (or light) in both the light and dark themes.
  CardScannerTheme? scannerTheme(ColorScheme scheme) {
    if (!brandedScanner) return null;
    final dark = scheme.onPrimaryFixedVariant;
    return CardScannerTheme(
      guideLockedColor: scheme.primaryFixed,
      guideRadius: 24,
      guideCornerWidth: 6,
      chipBackgroundColor: dark.withValues(alpha: 0.85),
      hintBackgroundColor: dark.withValues(alpha: 0.85),
      controlBackgroundColor: dark.withValues(alpha: 0.6),
    );
  }

  ExampleSettings copyWith({
    bool? requireExpiry,
    bool? requireName,
    CardValidation? validation,
    ScanTimeout? timeout,
    bool? acceptExpired,
    CardOrientation? cardOrientation,
    bool? restrictToGuide,
    CameraResolution? resolution,
    bool? haptics,
    ThemeMode? themeMode,
    bool? brandedScanner,
  }) => ExampleSettings(
    requireExpiry: requireExpiry ?? this.requireExpiry,
    requireName: requireName ?? this.requireName,
    validation: validation ?? this.validation,
    timeout: timeout ?? this.timeout,
    acceptExpired: acceptExpired ?? this.acceptExpired,
    cardOrientation: cardOrientation ?? this.cardOrientation,
    restrictToGuide: restrictToGuide ?? this.restrictToGuide,
    resolution: resolution ?? this.resolution,
    haptics: haptics ?? this.haptics,
    themeMode: themeMode ?? this.themeMode,
    brandedScanner: brandedScanner ?? this.brandedScanner,
  );

  @override
  bool operator ==(Object other) =>
      other is ExampleSettings &&
      other.requireExpiry == requireExpiry &&
      other.requireName == requireName &&
      other.validation == validation &&
      other.timeout == timeout &&
      other.acceptExpired == acceptExpired &&
      other.cardOrientation == cardOrientation &&
      other.restrictToGuide == restrictToGuide &&
      other.resolution == resolution &&
      other.haptics == haptics &&
      other.themeMode == themeMode &&
      other.brandedScanner == brandedScanner;

  @override
  int get hashCode => Object.hash(
    requireExpiry,
    requireName,
    validation,
    timeout,
    acceptExpired,
    cardOrientation,
    restrictToGuide,
    resolution,
    haptics,
    themeMode,
    brandedScanner,
  );
}
