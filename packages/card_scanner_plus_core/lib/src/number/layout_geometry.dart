import 'dart:math' as math;

import 'digit_token.dart';

/// How far apart, in position and size, two digit groups may be and still
/// belong to the same card number.
///
/// Horizontal limits are measured in character widths or group widths and
/// vertical limits in group heights, so they don't depend on the image's
/// aspect ratio or on how much of the frame the card fills.
final class LayoutTolerances {
  /// Creates tolerances. The defaults suit embossed and printed cards.
  const LayoutTolerances({
    this.rowMinVerticalOverlap = 0.6,
    this.maxHeightDifference = 0.25,
    this.rowMaxGapChars = 3,
    this.columnMaxGapHeights = 1.5,
    this.columnAlignment = 0.3,
    this.columnMaxWidthDifference = 0.35,
  });

  /// Groups on one row must share at least this fraction of the shorter
  /// group's height.
  final double rowMinVerticalOverlap;

  /// Linked groups' heights may differ by at most this fraction of the
  /// taller one.
  final double maxHeightDifference;

  /// The largest horizontal gap between groups on one row, in character
  /// widths.
  final double rowMaxGapChars;

  /// The largest vertical gap between stacked groups, in group heights.
  final double columnMaxGapHeights;

  /// Stacked groups' left edges or centres may differ by at most this
  /// fraction of their width.
  final double columnAlignment;

  /// Stacked groups' widths may differ by at most this fraction of the wider
  /// one.
  final double columnMaxWidthDifference;

  /// Whether [right] continues the row of [left].
  bool sameRow(DigitToken left, DigitToken right) {
    final a = left.box;
    final b = right.box;
    final minHeight = math.min(a.height, b.height);
    if (a.verticalOverlap(b) < rowMinVerticalOverlap * minHeight) return false;
    if (!_similarHeight(a.height, b.height)) return false;
    final charWidth = (left.charWidth + right.charWidth) / 2;
    final gap = b.left - a.right;
    return gap >= -0.5 * charWidth && gap <= rowMaxGapChars * charWidth;
  }

  /// Whether [lower] sits directly under [upper] in a column.
  bool stacked(DigitToken upper, DigitToken lower) {
    final a = upper.coreBox;
    final b = lower.coreBox;
    if (!_similarHeight(a.height, b.height)) return false;
    final averageHeight = (a.height + b.height) / 2;
    final gap = b.top - a.bottom;
    if (gap < -0.25 * averageHeight) return false;
    if (gap > columnMaxGapHeights * averageHeight) return false;
    final wider = math.max(a.width, b.width);
    if (wider - math.min(a.width, b.width) > columnMaxWidthDifference * wider) {
      return false;
    }
    final tolerance = columnAlignment * (a.width + b.width) / 2;
    return (a.left - b.left).abs() <= tolerance ||
        (a.centerX - b.centerX).abs() <= tolerance;
  }

  bool _similarHeight(double a, double b) =>
      (a - b).abs() <= maxHeightDifference * math.max(a, b);
}

/// How a run of digit-group lengths relates to the groupings cards print.
enum GroupingMatch {
  /// Exactly a known grouping, such as 4-4-4-4.
  exact,

  /// A known grouping with some spaces missing, such as 8-4-4, or one
  /// unspaced run of 13 to 19 digits.
  merged,

  /// Any other split of 13 to 19 digits.
  irregular,
}

/// The digit groupings printed on cards.
final class CardGroupings {
  /// Creates a set of groupings.
  const CardGroupings([this.groupings = standard]);

  /// 4-4-4-4, 4-6-5 (American Express), 4-6-4 (Diners Club), 4-4-5 and
  /// 4-4-4-4-3.
  static const List<List<int>> standard = [
    [4, 4, 4, 4],
    [4, 6, 5],
    [4, 6, 4],
    [4, 4, 5],
    [4, 4, 4, 4, 3],
  ];

  /// The known groupings.
  final List<List<int>> groupings;

  /// How [lengths] matches a known grouping, or null if the total isn't 13 to
  /// 19 digits.
  GroupingMatch? classify(List<int> lengths) {
    final total = lengths.fold(0, (sum, length) => sum + length);
    if (total < 13 || total > 19) return null;
    if (groupings.any((grouping) => _equal(grouping, lengths))) {
      return GroupingMatch.exact;
    }
    if (lengths.length == 1) return GroupingMatch.merged;
    final cuts = _cuts(lengths);
    for (final grouping in groupings) {
      if (grouping.fold(0, (sum, length) => sum + length) != total) continue;
      if (_cuts(grouping).containsAll(cuts)) return GroupingMatch.merged;
    }
    return GroupingMatch.irregular;
  }

  /// Whether [lengths] is exactly a known grouping.
  bool isExact(List<int> lengths) =>
      groupings.any((grouping) => _equal(grouping, lengths));

  /// The group counts that known groupings have.
  Set<int> get groupCounts => {
    for (final grouping in groupings) grouping.length,
  };

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// The digit offsets where one group ends and the next begins.
  static Set<int> _cuts(List<int> lengths) {
    var offset = 0;
    return {for (var i = 0; i < lengths.length - 1; i++) offset += lengths[i]};
  }
}
