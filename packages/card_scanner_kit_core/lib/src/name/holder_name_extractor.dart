import 'dart:math' as math;

import '../geometry/normalized_rect.dart';
import '../parser/field_read.dart';
import '../parser/parse_context.dart';
import 'name_stop_words.dart';

/// Finds the cardholder name in a frame. Latin script only.
///
/// - A candidate has 2 to 5 words of letters (plus `.`, `-` and `'`) and at
///   most [maxLength] characters, the ISO/IEC 7813 limit. Five words allow
///   names such as `MOHAMMED BIN ALI AL SAUD`.
/// - Lines with a word from [stopWords] (networks, card tiers, bank names,
///   printed labels) are skipped.
/// - Candidates near the number and about as tall as its digits score
///   higher. The name may sit in any direction from the number: below it on
///   most fronts, beside it on column layouts.
final class HolderNameExtractor implements FieldExtractor<FieldRead<String>> {
  /// Creates an extractor.
  const HolderNameExtractor({
    this.stopWords = defaultHolderNameStopWords,
    this.maxLength = 26,
  });

  /// Upper-case words that never appear in a cardholder name.
  final Set<String> stopWords;

  /// The longest name accepted, in characters.
  final int maxLength;

  static final _spaces = RegExp(r'\s+');
  static final _nameWord = RegExp(r"^[A-Za-z][A-Za-z.'\-]*$");
  static final _nonLetters = RegExp('[^A-Z]');
  static const _edgeJunk = "|[](){}<>.,:;'\"-_!";

  @override
  FieldRead<String>? extract(ParseContext context) {
    final number = context.number;
    final numberBox = number?.box;
    final groupBoxes = number?.boxes ?? const <NormalizedRect>[];
    final digitHeight = groupBoxes.isEmpty
        ? null
        : groupBoxes.fold(0.0, (sum, box) => sum + box.height) /
              groupBoxes.length;
    final groupWidth = groupBoxes.isEmpty
        ? null
        : groupBoxes.fold(0.0, (sum, box) => sum + box.width) /
              groupBoxes.length;

    FieldRead<String>? best;
    for (final line in context.lines) {
      final candidate = _candidate(line.text);
      if (candidate == null) continue;
      final box = line.box.sliceHorizontally(
        candidate.start / line.text.length,
        candidate.end / line.text.length,
      );
      if (groupBoxes.any(
        (group) => group.intersectionArea(box) > 0.3 * box.area,
      )) {
        continue;
      }

      var score =
          0.45 +
          switch (candidate.words) {
            2 => 0.15,
            3 => 0.2,
            _ => 0.1,
          } +
          (candidate.upperCase ? 0.1 : 0);
      if (numberBox != null && digitHeight != null && groupWidth != null) {
        final ratio = box.height / digitHeight;
        score += ratio >= 0.4 && ratio <= 1.15
            ? 0.15
            : ratio > 1.15
            ? -0.1
            : 0;
        final dx = math.max(
          0,
          math.max(numberBox.left - box.right, box.left - numberBox.right),
        );
        final dy = math.max(
          0,
          math.max(numberBox.top - box.bottom, box.top - numberBox.bottom),
        );
        final distance = dx / groupWidth + dy / digitHeight;
        score += 0.2 / (1 + 0.5 * distance);
      } else {
        score += 0.1;
      }
      final confidence = (score * (0.75 + 0.25 * line.confidence))
          .clamp(0, 1)
          .toDouble();
      if (best == null || confidence > best.confidence) {
        best = FieldRead(candidate.name, confidence: confidence, boxes: [box]);
      }
    }
    return best;
  }

  /// The name-like part of [text]: the whole line, or the words before the
  /// first word with a digit (a recognizer may join the name and the expiry
  /// date into one line).
  ({String name, int start, int end, int words, bool upperCase})? _candidate(
    String text,
  ) {
    final matches = _spaces.allMatches(text);
    var start = 0;
    var end = 0;
    final words = <String>[];
    var wordStart = 0;
    for (final boundary in [
      ...matches.map((m) => (m.start, m.end)),
      (text.length, text.length),
    ]) {
      final raw = text.substring(wordStart, boundary.$1);
      final word = _trimJunk(raw);
      if (word.isNotEmpty) {
        if (!_nameWord.hasMatch(word)) {
          if (word.contains(RegExp('[0-9]'))) break;
          return null;
        }
        if (words.isEmpty) start = wordStart;
        words.add(word);
        end = boundary.$1;
      }
      wordStart = boundary.$2;
    }
    if (words.length < 2 || words.length > 5) return null;

    final name = words.join(' ');
    final upper = name.toUpperCase();
    if (upper.length > maxLength) return null;
    final letters = [
      for (final word in upper.split(' ')) word.replaceAll(_nonLetters, ''),
    ];
    if (letters.join().length < 4) return null;
    if (letters.every((word) => word.length < 2)) return null;
    if (letters.any(stopWords.contains)) return null;
    return (
      name: upper,
      start: start,
      end: end,
      words: words.length,
      upperCase: name == upper,
    );
  }

  static String _trimJunk(String word) {
    var start = 0;
    var end = word.length;
    while (start < end && _edgeJunk.contains(word[start])) {
      start++;
    }
    // Keep a trailing period on initials ("A."), drop other junk.
    while (end > start &&
        _edgeJunk.contains(word[end - 1]) &&
        !(word[end - 1] == '.' && end - start == 2)) {
      end--;
    }
    return word.substring(start, end);
  }
}
