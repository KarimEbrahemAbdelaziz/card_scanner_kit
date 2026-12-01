import 'dart:math' as math;

import '../brand/luhn.dart';
import '../geometry/normalized_rect.dart';
import '../model/card_number.dart';
import '../model/enums.dart';
import '../ocr/ocr_line.dart';
import '../parser/field_read.dart';
import '../parser/parse_context.dart';
import 'digit_token.dart';
import 'layout_geometry.dart';

/// Finds the card number in a frame, whether its digit groups are printed in
/// one row, one column or a 2×2 grid.
///
/// The steps:
///
/// 1. Split every line into digit groups, repairing common misreads (`O` as
///    `0`, `I` as `1`, …) and keeping alternative readings where an edge
///    character may be a box border.
/// 2. Drop distractors: phone number lines and the security code next to a
///    CVV or SECURITY CODE label.
/// 3. Link groups by position: along a row, down a column, or into a grid.
/// 4. Keep runs whose groups form a known grouping (such as 4-4-4-4) and
///    whose digits pass validation.
/// 5. Rank by Luhn, brand and length, grouping, geometric regularity and
///    recognizer confidence.
final class CardNumberExtractor implements FieldExtractor<NumberRead> {
  /// Creates an extractor.
  const CardNumberExtractor({
    this.tolerances = const LayoutTolerances(),
    this.groupings = const CardGroupings(),
    this.tokenizer = const DigitTokenizer(),
  });

  /// How far apart groups of one number may be.
  final LayoutTolerances tolerances;

  /// The digit groupings cards print.
  final CardGroupings groupings;

  /// Splits lines into digit groups.
  final DigitTokenizer tokenizer;

  static final _phoneLine = RegExp(
    r'\+\s?\d|\b(TEL|PHONE|CALL|FAX|HOTLINE|MOBILE|WHATSAPP|TOLL)\b',
    caseSensitive: false,
  );
  static final _securityCodeLabel = RegExp(
    r'\b(CVV2?|CVC2?|CID|CSC|SECURITY\s*CODE|CARD\s*VERIFICATION)\b',
    caseSensitive: false,
  );

  /// The most groups one row candidate may span.
  static const _maxRunTokens = 8;

  /// Above this many reading combinations, only full readings are tried.
  static const _maxCombinations = 64;

  @override
  NumberRead? extract(ParseContext context) {
    final ranked = candidates(context);
    return ranked.isEmpty ? null : ranked.first;
  }

  /// Every acceptable card number in [context], best first.
  ///
  /// Useful for debugging; [extract] returns the first one.
  List<NumberRead> candidates(ParseContext context) {
    final rows = _mergeRows(_segments(context.lines));
    final best = <String, _Scored>{};
    final raw = [
      ..._rowCandidates(rows),
      ..._stackCandidates(rows, 1, CardNumberLayout.column),
      ..._stackCandidates(rows, 2, CardNumberLayout.grid),
    ];
    for (final candidate in raw) {
      final scored = _score(candidate, context);
      if (scored == null) continue;
      final existing = best[scored.digits];
      if (existing == null || scored.score > existing.score) {
        best[scored.digits] = scored;
      }
    }
    final ranked = best.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    _preferSixteenDigits(ranked);
    return [
      for (final scored in ranked)
        NumberRead(
          CardNumber.tryParse(scored.digits, registry: context.brands)!,
          confidence: scored.score,
          boxes: [for (final reading in scored.candidate.readings) reading.box],
          layout: scored.candidate.layout,
        ),
    ];
  }

  // ---------------------------------------------------------------- groups

  List<List<DigitToken>> _segments(List<OcrLine> lines) {
    final segments = <List<DigitToken>>[];
    for (var i = 0; i < lines.length; i++) {
      if (_phoneLine.hasMatch(lines[i].text)) continue;
      segments.addAll(tokenizer.segments(lines[i], i));
    }
    final excluded = _securityCodeTokens(lines, segments);
    if (excluded.isEmpty) return segments;

    final result = <List<DigitToken>>[];
    for (final segment in segments) {
      var current = <DigitToken>[];
      for (final token in segment) {
        if (excluded.contains(token)) {
          if (current.isNotEmpty) result.add(current);
          current = [];
        } else {
          current.add(token);
        }
      }
      if (current.isNotEmpty) result.add(current);
    }
    return result;
  }

  /// Tokens that are probably the security code: after a CVV-style label on
  /// the same line, or short groups just right of or below such a label.
  Set<DigitToken> _securityCodeTokens(
    List<OcrLine> lines,
    List<List<DigitToken>> segments,
  ) {
    final labels = <({int line, NormalizedRect box, double charWidth})>[];
    for (var i = 0; i < lines.length; i++) {
      final text = lines[i].text;
      for (final match in _securityCodeLabel.allMatches(text)) {
        final box = lines[i].box.sliceHorizontally(
          match.start / text.length,
          match.end / text.length,
        );
        labels.add((
          line: i,
          box: box,
          charWidth: box.width / (match.end - match.start),
        ));
      }
    }
    if (labels.isEmpty) return const {};

    final excluded = <DigitToken>{};
    for (final token in segments.expand((segment) => segment)) {
      final b = token.box;
      for (final label in labels) {
        final l = label.box;
        final cw = label.charWidth;
        if (token.lineIndex == label.line) {
          if (b.left >= l.right - cw) excluded.add(token);
          continue;
        }
        if (token.readings.first.digits.length > 4) continue;
        final rightOf =
            b.centerY >= l.top - l.height &&
            b.centerY <= l.bottom + l.height &&
            b.left >= l.left &&
            b.left - l.right <= 12 * cw;
        final below =
            b.top >= l.bottom - 0.25 * l.height &&
            b.top - l.bottom <= 2 * l.height &&
            b.centerX >= l.left - 3 * cw &&
            b.centerX <= l.right + 6 * cw;
        if (rightOf || below) excluded.add(token);
      }
    }
    return excluded;
  }

  /// Joins segments from different lines that continue the same row, for
  /// recognizers that return each group of a row as its own line.
  List<List<DigitToken>> _mergeRows(List<List<DigitToken>> segments) {
    final next = _link(segments.length, (a, b) {
      final left = segments[a].last;
      final right = segments[b].first;
      if (left.lineIndex == right.lineIndex) return null;
      if (!tolerances.sameRow(left, right)) return null;
      return right.box.left - left.box.right;
    });
    return [
      for (final chain in _chains(next))
        [for (final index in chain) ...segments[index]],
    ];
  }

  // ------------------------------------------------------------ candidates

  Iterable<_Candidate> _rowCandidates(List<List<DigitToken>> rows) sync* {
    for (final row in rows) {
      for (var i = 0; i < row.length; i++) {
        var minimumDigits = 0;
        for (var j = i; j < math.min(row.length, i + _maxRunTokens); j++) {
          minimumDigits += row[j].readings
              .map((reading) => reading.digits.length)
              .reduce(math.min);
          if (minimumDigits > 19) break;
          final run = row.sublist(i, j + 1);
          for (final readings in _combinations(run)) {
            final match = groupings.classify([
              for (final reading in readings) reading.digits.length,
            ]);
            if (match == null) continue;
            yield _Candidate(readings, run, CardNumberLayout.row, match);
          }
        }
      }
    }
  }

  /// Candidates made of pieces stacked top to bottom: single groups for a
  /// column ([piecesPerRow] 1) or pairs of groups for a grid (2).
  Iterable<_Candidate> _stackCandidates(
    List<List<DigitToken>> rows,
    int piecesPerRow,
    CardNumberLayout layout,
  ) sync* {
    final pieces = [
      for (final row in rows)
        for (var i = 0; i + piecesPerRow <= row.length; i++)
          row.sublist(i, i + piecesPerRow),
    ];
    if (pieces.length < 2) return;

    final next = _link(pieces.length, (a, b) {
      final upper = pieces[a];
      final lower = pieces[b];
      for (var i = 0; i < piecesPerRow; i++) {
        if (!tolerances.stacked(upper[i], lower[i])) return null;
      }
      return lower.first.box.top - upper.first.box.bottom;
    });

    final rowCounts = {
      for (final count in groupings.groupCounts)
        if (count % piecesPerRow == 0 && count ~/ piecesPerRow >= 2)
          count ~/ piecesPerRow,
    };
    for (final chain in _chains(next)) {
      for (final rowCount in rowCounts) {
        for (var start = 0; start + rowCount <= chain.length; start++) {
          final tokens = [
            for (final index in chain.sublist(start, start + rowCount))
              ...pieces[index],
          ];
          for (final readings in _combinations(tokens)) {
            final lengths = [
              for (final reading in readings) reading.digits.length,
            ];
            if (!groupings.isExact(lengths)) continue;
            yield _Candidate(readings, tokens, layout, GroupingMatch.exact);
          }
        }
      }
    }
  }

  /// Every choice of one reading per token, or only the full readings when
  /// there would be too many choices.
  Iterable<List<DigitReading>> _combinations(List<DigitToken> tokens) sync* {
    final total = tokens.fold(1, (product, t) => product * t.readings.length);
    if (total > _maxCombinations) {
      yield [for (final token in tokens) token.readings.first];
      return;
    }
    final indices = List.filled(tokens.length, 0);
    while (true) {
      yield [
        for (var i = 0; i < tokens.length; i++) tokens[i].readings[indices[i]],
      ];
      var position = tokens.length - 1;
      while (position >= 0 &&
          ++indices[position] == tokens[position].readings.length) {
        indices[position] = 0;
        position--;
      }
      if (position < 0) return;
    }
  }

  // --------------------------------------------------------------- scoring

  _Scored? _score(_Candidate candidate, ParseContext context) {
    final digits = candidate.readings.map((reading) => reading.digits).join();
    if (!context.brands.allowsLength(digits)) return null;
    final luhn = Luhn.isValid(digits);
    final acceptable = switch (context.validation) {
      CardValidation.strict => luhn,
      CardValidation.lenient => luhn || candidate.match == GroupingMatch.exact,
    };
    if (!acceptable) return null;

    var repairs = 0;
    var strips = 0;
    for (final reading in candidate.readings) {
      repairs += reading.repairs;
      strips += reading.strips;
    }
    final confidence =
        candidate.tokens.fold(0.0, (sum, token) => sum + token.confidence) /
        candidate.tokens.length;
    final score =
        (luhn ? 0.35 : 0) +
        (context.brands.ruleFor(digits) != null ? 0.15 : 0.05) +
        switch (candidate.match) {
          GroupingMatch.exact => 0.15,
          GroupingMatch.merged => 0.08,
          GroupingMatch.irregular => 0,
        } +
        0.10 * _regularity(candidate) +
        0.25 * confidence -
        0.04 * repairs -
        0.03 * strips;
    return _Scored(candidate, digits, score.clamp(0, 1).toDouble());
  }

  /// How evenly the groups are sized and spaced, from 0 to 1.
  double _regularity(_Candidate candidate) {
    final boxes = [for (final reading in candidate.readings) reading.box];
    if (boxes.length < 2) return 0.6;
    final heights = [for (final box in boxes) box.height];
    final meanHeight = _mean(heights);
    final heightSpread = _meanDeviation(heights) / meanHeight;

    final double spacingSpread;
    switch (candidate.layout) {
      case CardNumberLayout.row:
        final charWidth = _mean([
          for (final token in candidate.tokens) token.charWidth,
        ]);
        spacingSpread =
            _meanDeviation([
              for (var i = 1; i < boxes.length; i++)
                boxes[i].left - boxes[i - 1].right,
            ]) /
            (2 * charWidth);
      case CardNumberLayout.column:
        final widths = [for (final box in boxes) box.width];
        spacingSpread =
            _meanDeviation([
                  for (var i = 1; i < boxes.length; i++)
                    boxes[i].top - boxes[i - 1].bottom,
                ]) /
                meanHeight +
            _meanDeviation([for (final box in boxes) box.left]) / _mean(widths);
      case CardNumberLayout.grid:
        final widths = [for (final box in boxes) box.width];
        spacingSpread =
            _meanDeviation([
              for (var i = 0; i < boxes.length; i += 2) boxes[i].left,
            ]) /
            _mean(widths);
    }
    return (1 - heightSpread - spacingSpread).clamp(0, 1).toDouble();
  }

  /// When the best number has a 16-digit prefix that is acceptable on its
  /// own, the trailing group is more likely a nearby code than part of the
  /// number, so the 16-digit reading wins.
  void _preferSixteenDigits(List<_Scored> ranked) {
    if (ranked.isEmpty || ranked.first.digits.length <= 16) return;
    final prefix = ranked.first.digits.substring(0, 16);
    final index = ranked.indexWhere((scored) => scored.digits == prefix);
    if (index > 0) ranked.insert(0, ranked.removeAt(index));
  }

  // --------------------------------------------------------------- helpers

  /// For each item, the closest item it links to, where [distance] returns
  /// null for no link. Each item keeps at most one incoming link: the
  /// closest.
  static List<int?> _link(int count, double? Function(int a, int b) distance) {
    final next = List<int?>.filled(count, null);
    final nextDistance = List.filled(count, double.infinity);
    for (var a = 0; a < count; a++) {
      for (var b = 0; b < count; b++) {
        if (a == b) continue;
        final d = distance(a, b);
        if (d != null && d < nextDistance[a]) {
          next[a] = b;
          nextDistance[a] = d;
        }
      }
    }
    final incoming = List<int?>.filled(count, null);
    for (var a = 0; a < count; a++) {
      final b = next[a];
      if (b == null) continue;
      final current = incoming[b];
      if (current == null || nextDistance[a] < nextDistance[current]) {
        incoming[b] = a;
      }
    }
    for (var a = 0; a < count; a++) {
      final b = next[a];
      if (b != null && incoming[b] != a) next[a] = null;
    }
    return next;
  }

  /// Follows [next] links into chains. Every item ends up in one chain.
  static List<List<int>> _chains(List<int?> next) {
    final hasIncoming = List.filled(next.length, false);
    for (final b in next) {
      if (b != null) hasIncoming[b] = true;
    }
    final visited = List.filled(next.length, false);
    final chains = <List<int>>[];
    void walk(int start) {
      final chain = <int>[];
      int? current = start;
      while (current != null && !visited[current]) {
        visited[current] = true;
        chain.add(current);
        current = next[current];
      }
      chains.add(chain);
    }

    for (var i = 0; i < next.length; i++) {
      if (!hasIncoming[i]) walk(i);
    }
    for (var i = 0; i < next.length; i++) {
      if (!visited[i]) walk(i);
    }
    return chains;
  }

  static double _mean(List<double> values) =>
      values.fold(0.0, (sum, value) => sum + value) / values.length;

  static double _meanDeviation(List<double> values) {
    if (values.length < 2) return 0;
    final mean = _mean(values);
    return values.fold(0.0, (sum, value) => sum + (value - mean).abs()) /
        values.length;
  }
}

final class _Candidate {
  const _Candidate(this.readings, this.tokens, this.layout, this.match);

  final List<DigitReading> readings;
  final List<DigitToken> tokens;
  final CardNumberLayout layout;
  final GroupingMatch match;
}

final class _Scored {
  const _Scored(this.candidate, this.digits, this.score);

  final _Candidate candidate;
  final String digits;
  final double score;
}
