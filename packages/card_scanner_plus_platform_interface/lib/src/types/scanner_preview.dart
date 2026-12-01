import 'package:flutter/foundation.dart';

import '../wire.dart';

/// The camera preview of a running session, rendered into a Flutter
/// texture.
@immutable
final class ScannerPreview {
  /// Creates a preview description.
  const ScannerPreview({
    required this.textureId,
    required this.width,
    required this.height,
    this.quarterTurns = 0,
    this.hasTorch = false,
  });

  /// Decodes the wire map written by [toWire].
  factory ScannerPreview.fromWire(Object? value) {
    final map = wireMap(value, 'ScannerPreview');
    return ScannerPreview(
      textureId: wireInt(map, 'textureId'),
      width: wireDouble(map, 'width'),
      height: wireDouble(map, 'height'),
      quarterTurns: wireInt(map, 'quarterTurns', fallback: 0) % 4,
      hasTorch: wireBool(map, 'hasTorch', fallback: false),
    );
  }

  /// The id to pass to Flutter's `Texture` widget.
  final int textureId;

  /// The width of the texture's buffer, in pixels.
  final double width;

  /// The height of the texture's buffer, in pixels.
  final double height;

  /// Clockwise quarter turns to apply to the texture so it shows upright,
  /// from 0 to 3.
  final int quarterTurns;

  /// Whether the camera has a torch.
  final bool hasTorch;

  /// The width-to-height ratio of the preview as displayed, after
  /// [quarterTurns].
  double get displayAspectRatio =>
      quarterTurns.isOdd ? height / width : width / height;

  /// Encodes as a wire map.
  Map<String, Object?> toWire() => {
    'textureId': textureId,
    'width': width,
    'height': height,
    'quarterTurns': quarterTurns,
    'hasTorch': hasTorch,
  };

  @override
  bool operator ==(Object other) =>
      other is ScannerPreview &&
      other.textureId == textureId &&
      other.width == width &&
      other.height == height &&
      other.quarterTurns == quarterTurns &&
      other.hasTorch == hasTorch;

  @override
  int get hashCode =>
      Object.hash(textureId, width, height, quarterTurns, hasTorch);

  @override
  String toString() =>
      'ScannerPreview(texture $textureId, ${width.round()}×${height.round()}, '
      '$quarterTurns quarter turns, torch: $hasTorch)';
}
