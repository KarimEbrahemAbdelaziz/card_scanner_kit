import 'package:flutter/foundation.dart';

/// A rectangle in normalized coordinates of the upright camera image.
///
/// Both axes run from 0 to 1 with the origin at the top-left corner, after
/// the image has been rotated so the card text reads normally.
///
/// On the wire it is a list: `[left, top, width, height]`.
@immutable
final class NormalizedBox {
  /// Creates a box from its top-left corner and its size.
  const NormalizedBox({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  /// Decodes `[left, top, width, height]`.
  factory NormalizedBox.fromWire(Object? value) {
    if (value case [
      final num left,
      final num top,
      final num width,
      final num height,
    ]) {
      return NormalizedBox(
        left: left.toDouble(),
        top: top.toDouble(),
        width: width.toDouble(),
        height: height.toDouble(),
      );
    }
    throw FormatException('Expected [left, top, width, height]', value);
  }

  /// The whole image.
  static const full = NormalizedBox(left: 0, top: 0, width: 1, height: 1);

  /// The left edge.
  final double left;

  /// The top edge.
  final double top;

  /// The horizontal extent.
  final double width;

  /// The vertical extent.
  final double height;

  /// Encodes as `[left, top, width, height]`.
  List<double> toWire() => [left, top, width, height];

  @override
  bool operator ==(Object other) =>
      other is NormalizedBox &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);

  @override
  String toString() => 'NormalizedBox($left, $top, $width × $height)';
}
