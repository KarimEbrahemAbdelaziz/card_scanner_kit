import 'dart:math' as math;

/// An axis-aligned rectangle in normalized image coordinates.
///
/// Both axes run from 0 to 1, with the origin at the top-left corner of the
/// upright image. The axes are normalized separately, so a horizontal length
/// and a vertical length can't be compared unless the image's aspect ratio is
/// known. The parsers only ever compare widths with widths and heights with
/// heights.
final class NormalizedRect {
  /// Creates a rectangle from its top-left corner and its size.
  const NormalizedRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  /// Creates the rectangle that spans the given edges.
  const NormalizedRect.fromLTRB(
    double left,
    double top,
    double right,
    double bottom,
  ) : this(left: left, top: top, width: right - left, height: bottom - top);

  /// Reads a rectangle written by [toJson]: `[left, top, width, height]`.
  factory NormalizedRect.fromJson(Object? json) {
    if (json case [final num l, final num t, final num w, final num h]) {
      return NormalizedRect(
        left: l.toDouble(),
        top: t.toDouble(),
        width: w.toDouble(),
        height: h.toDouble(),
      );
    }
    throw FormatException('Expected [left, top, width, height]', json);
  }

  /// The smallest rectangle that contains every rectangle in [rects].
  ///
  /// Throws a [StateError] when [rects] is empty.
  factory NormalizedRect.union(Iterable<NormalizedRect> rects) {
    final iterator = rects.iterator;
    if (!iterator.moveNext()) {
      throw StateError('Cannot take the union of no rectangles');
    }
    var result = iterator.current;
    while (iterator.moveNext()) {
      result = result.expandToInclude(iterator.current);
    }
    return result;
  }

  /// The left edge.
  final double left;

  /// The top edge.
  final double top;

  /// The horizontal extent.
  final double width;

  /// The vertical extent.
  final double height;

  /// The right edge.
  double get right => left + width;

  /// The bottom edge.
  double get bottom => top + height;

  /// The horizontal centre.
  double get centerX => left + width / 2;

  /// The vertical centre.
  double get centerY => top + height / 2;

  /// The area, in normalized units.
  double get area => width * height;

  /// The length of the vertical range shared with [other], or 0 if none.
  double verticalOverlap(NormalizedRect other) =>
      math.max(0, math.min(bottom, other.bottom) - math.max(top, other.top));

  /// The length of the horizontal range shared with [other], or 0 if none.
  double horizontalOverlap(NormalizedRect other) =>
      math.max(0, math.min(right, other.right) - math.max(left, other.left));

  /// The area shared with [other], or 0 if they don't intersect.
  double intersectionArea(NormalizedRect other) =>
      verticalOverlap(other) * horizontalOverlap(other);

  /// The smallest rectangle containing both this rectangle and [other].
  NormalizedRect expandToInclude(NormalizedRect other) =>
      NormalizedRect.fromLTRB(
        math.min(left, other.left),
        math.min(top, other.top),
        math.max(right, other.right),
        math.max(bottom, other.bottom),
      );

  /// The vertical strip between two horizontal fractions of this rectangle.
  ///
  /// Used to estimate where a word sits inside a line box: on cards, digits
  /// and spaces have roughly equal widths.
  NormalizedRect sliceHorizontally(double startFraction, double endFraction) =>
      NormalizedRect(
        left: left + width * startFraction,
        top: top,
        width: width * (endFraction - startFraction),
        height: height,
      );

  /// Writes this rectangle as `[left, top, width, height]`.
  List<double> toJson() => [left, top, width, height];

  @override
  bool operator ==(Object other) =>
      other is NormalizedRect &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);

  @override
  String toString() =>
      'NormalizedRect(${_f(left)}, ${_f(top)}, ${_f(width)} × ${_f(height)})';

  static String _f(double value) => value.toStringAsFixed(3);
}
