import 'dart:math' as math;

import '../geometry/normalized_rect.dart';
import '../model/card_expiry.dart';
import '../number/digit_token.dart';
import '../ocr/ocr_line.dart';
import '../parser/field_read.dart';
import '../parser/parse_context.dart';

/// Finds the expiry date in a frame.
///
/// - Reads `MM/YY`, `MM/YYYY` and `MM-YY`, repairing misread digits.
/// - Uses labels as anchors: VALID THRU, GOOD THRU, EXP, EXPIRY, EXP. DATE,
///   MONTH/YEAR and more, including labels wrapped over two lines. The value
///   may be on the same line, to the right of the label, or below it.
/// - Ignores dates after VALID FROM or MEMBER SINCE labels.
/// - Accepts a date without a separator (`1029`) only next to an expiry
///   label.
/// - Without a label, takes the latest plausible date.
final class ExpiryExtractor implements FieldExtractor<FieldRead<CardExpiry>> {
  /// Creates an extractor. Dates more than [maxYearsBehind] years before or
  /// [maxYearsAhead] years after now are ignored.
  const ExpiryExtractor({this.maxYearsAhead = 20, this.maxYearsBehind = 1});

  /// How many years ahead of now an expiry may be.
  final int maxYearsAhead;

  /// How many years before now an expiry may be. Older dates are printed
  /// "member since" or "valid from" dates, not expiries.
  final int maxYearsBehind;

  static const _digit = '[0-9OoQDIl|SsBZ]';
  static final _separated = RegExp(
    '(?<![0-9])($_digit{2})\\s?[/\\\\-]\\s?($_digit{4}|$_digit{2})(?![0-9])',
  );
  static final _unseparated = RegExp(
    r'(?<![0-9])(0[1-9]|1[0-2])\s?([0-9]{2})(?![0-9])',
  );
  static final _expiryLabel = RegExp(
    r'(VALID|GOOD)\s*(THRU|THROUGH|UNTIL|TILL)|\bTHRU\b|\bEXP(IRY|IRES|IRATION)?\b\.?(\s*DATE)?|\bUNTIL\b|MONTH\s*/\s*YEAR|\bMM\s*/\s*YY\b',
    caseSensitive: false,
  );
  static final _startLabel = RegExp(
    r'(VALID|MEMBER)\s*(FROM|SINCE)|\bFROM\b|\bSINCE\b|\bISSUED?\b',
    caseSensitive: false,
  );

  @override
  FieldRead<CardExpiry>? extract(ParseContext context) {
    final lines = context.lines;
    final numberBoxes = context.number?.boxes ?? const <NormalizedRect>[];
    final labels = _labels(lines);

    _Hit? best;
    for (var i = 0; i < lines.length; i++) {
      for (final hit in _hits(lines[i], i, labels)) {
        if (hit.kind == _LabelKind.start) continue;
        if (!hit.separated && hit.kind != _LabelKind.expiry) continue;
        final year = hit.expiry.year;
        if (year < context.now.year - maxYearsBehind ||
            year > context.now.year + maxYearsAhead) {
          continue;
        }
        if (numberBoxes.any(
          (box) => box.intersectionArea(hit.box) > 0.5 * hit.box.area,
        )) {
          continue;
        }
        if (best == null ||
            hit.score > best.score ||
            (hit.score == best.score &&
                hit.expiry.compareTo(best.expiry) > 0)) {
          best = hit;
        }
      }
    }
    if (best == null) return null;
    return FieldRead(
      best.expiry,
      confidence: best.score * (0.75 + 0.25 * lines[best.line].confidence),
      boxes: [best.box],
    );
  }

  List<_Label> _labels(List<OcrLine> lines) => [
    for (var i = 0; i < lines.length; i++)
      for (final (pattern, kind) in [
        (_expiryLabel, _LabelKind.expiry),
        (_startLabel, _LabelKind.start),
      ])
        for (final match in pattern.allMatches(lines[i].text))
          _Label(
            line: i,
            start: match.start,
            end: match.end,
            kind: kind,
            box: _slice(lines[i], match.start, match.end),
          ),
  ];

  Iterable<_Hit> _hits(OcrLine line, int index, List<_Label> labels) sync* {
    final text = line.text;
    final ownLabels = labels.where((label) => label.line == index).toList();
    final hasExpiryLabel = ownLabels.any((l) => l.kind == _LabelKind.expiry);

    for (final match in _separated.allMatches(text)) {
      final month = _repair(match[1]!);
      final year = _repair(match[2]!);
      if (month == null || year == null) continue;
      final expiry = _create(int.parse(month), int.parse(year));
      if (expiry == null) continue;
      yield _associate(line, index, match, expiry, labels, separated: true);
    }

    for (final match in _unseparated.allMatches(text)) {
      // A bare 4-digit group is usually part of the number. Count it only
      // after an expiry label on this line, or next to one elsewhere.
      if (hasExpiryLabel &&
          !ownLabels.any(
            (l) => l.kind == _LabelKind.expiry && l.end <= match.start,
          )) {
        continue;
      }
      final expiry = _create(int.parse(match[1]!), int.parse(match[2]!));
      if (expiry == null) continue;
      yield _associate(line, index, match, expiry, labels, separated: false);
    }
  }

  _Hit _associate(
    OcrLine line,
    int index,
    RegExpMatch match,
    CardExpiry expiry,
    List<_Label> labels, {
    required bool separated,
  }) {
    final box = _slice(line, match.start, match.end);

    // A label earlier on the same line wins: "VALID FROM 01/24 THRU 01/29".
    _Label? sameLine;
    for (final label in labels) {
      if (label.line == index &&
          label.end <= match.start &&
          (sameLine == null || label.end > sameLine.end)) {
        sameLine = label;
      }
    }
    if (sameLine != null) {
      return _Hit(expiry, box, index, sameLine.kind, separated, 0.9);
    }

    // Otherwise the closest label to the left or above.
    _Label? nearest;
    var nearestDistance = double.infinity;
    for (final label in labels) {
      if (label.line == index) continue;
      final distance = _distance(label, box);
      if (distance != null && distance < nearestDistance) {
        nearest = label;
        nearestDistance = distance;
      }
    }
    if (nearest != null) {
      return _Hit(expiry, box, index, nearest.kind, separated, 0.85);
    }
    return _Hit(expiry, box, index, _LabelKind.none, separated, 0.6);
  }

  /// How far [box] is from [label] when it sits to the label's right or
  /// below it, in label character widths or heights; null otherwise.
  double? _distance(_Label label, NormalizedRect box) {
    final l = label.box;
    final charWidth = l.width / math.max(1, label.end - label.start);
    // Generous vertical band: labels wrapped over two lines ("EXP." above
    // "DATE") put the value beside both lines.
    final besideBand =
        box.centerY >= l.top - l.height && box.centerY <= l.bottom + l.height;
    final gapRight = box.left - l.right;
    if (besideBand && gapRight >= -charWidth && gapRight <= 12 * charWidth) {
      return math.max(0, gapRight) / charWidth;
    }
    final gapBelow = box.top - l.bottom;
    if (gapBelow >= -0.25 * l.height &&
        gapBelow <= 2 * l.height &&
        box.left <= l.right + 3 * charWidth &&
        box.right >= l.left - 3 * charWidth) {
      return math.max(0, gapBelow) / l.height * 3;
    }
    return null;
  }

  static NormalizedRect _slice(OcrLine line, int start, int end) => line.box
      .sliceHorizontally(start / line.text.length, end / line.text.length);

  /// Repairs misread digits; null unless at least one real digit remains.
  static String? _repair(String text) {
    var realDigits = 0;
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      final unit = char.codeUnitAt(0);
      if (unit >= 0x30 && unit <= 0x39) {
        realDigits++;
        buffer.write(char);
      } else if (DigitTokenizer.repairs[char] case final digit?) {
        buffer.write(digit);
      } else {
        return null;
      }
    }
    return realDigits == 0 ? null : buffer.toString();
  }

  static CardExpiry? _create(int month, int year) {
    if (month < 1 || month > 12) return null;
    if (year >= 100 && (year < 2000 || year > 2099)) return null;
    return CardExpiry(month, year);
  }
}

enum _LabelKind { expiry, start, none }

final class _Label {
  const _Label({
    required this.line,
    required this.start,
    required this.end,
    required this.kind,
    required this.box,
  });

  final int line;
  final int start;
  final int end;
  final _LabelKind kind;
  final NormalizedRect box;
}

final class _Hit {
  const _Hit(
    this.expiry,
    this.box,
    this.line,
    this.kind,
    this.separated,
    this.score,
  );

  final CardExpiry expiry;
  final NormalizedRect box;
  final int line;
  final _LabelKind kind;
  final bool separated;
  final double score;
}
