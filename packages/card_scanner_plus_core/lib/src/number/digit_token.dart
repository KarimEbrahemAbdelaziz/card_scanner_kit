import 'dart:math' as math;

import '../geometry/normalized_rect.dart';
import '../ocr/ocr_line.dart';

/// One way to read a [DigitToken] as digits.
final class DigitReading {
  /// Creates a reading.
  const DigitReading(
    this.digits, {
    required this.box,
    this.repairs = 0,
    this.strips = 0,
  });

  /// The digits, after repairs.
  final String digits;

  /// Where these digits sit in the frame.
  final NormalizedRect box;

  /// How many letters were read as digits, for example `O` as `0`.
  final int repairs;

  /// How many edge characters were dropped as box borders.
  final int strips;

  @override
  String toString() => 'DigitReading(${digits.length} digits)';
}

/// A word of an OCR line that reads as a group of digits.
///
/// A token can have several [readings] when an edge character might be a box
/// border or a `1`. For example `|4464|` reads as `4464`, `14464`, `44641`
/// and `144641`; the number's grouping, the Luhn check and the frame voting
/// decide which one is right.
final class DigitToken {
  /// Creates a token.
  const DigitToken({
    required this.lineIndex,
    required this.box,
    required this.coreBox,
    required this.charCount,
    required this.confidence,
    required this.readings,
  });

  /// The index of the source line in the frame.
  final int lineIndex;

  /// Where the token sits, borders included.
  final NormalizedRect box;

  /// Where the token sits without edge characters that may be box borders.
  ///
  /// Used to align stacked groups, where one group's borders may be
  /// recognized and another's not.
  final NormalizedRect coreBox;

  /// How many characters the token spans, borders included.
  final int charCount;

  /// The recognizer's confidence in the source line.
  final double confidence;

  /// Every plausible reading, the full reading first.
  final List<DigitReading> readings;

  /// The average character width, in normalized horizontal units.
  double get charWidth => box.width / math.max(1, charCount);

  @override
  String toString() =>
      'DigitToken(line $lineIndex, ${readings.map((r) => r.digits.length).join('/')} digits)';
}

/// Splits OCR lines into runs of neighbouring digit tokens.
final class DigitTokenizer {
  /// Creates a tokenizer.
  const DigitTokenizer();

  /// Letters that recognizers commonly return for digits.
  static const Map<String, String> repairs = {
    'O': '0',
    'o': '0',
    'Q': '0',
    'D': '0',
    'I': '1',
    'l': '1',
    'i': '1',
    '|': '1',
    '!': '1',
    'Z': '2',
    'z': '2',
    'S': '5',
    's': '5',
    'G': '6',
    'b': '6',
    'T': '7',
    'B': '8',
    'g': '9',
    'q': '9',
  };

  /// Characters that are never digits and are dropped at a word's edges.
  static const String _edgePunctuation = '[](){}<>.,:;"\'';

  /// Characters at a word's edge that may be a box border or a `1`.
  static const String _ambiguousEdges = '|!Il1i';

  static final _words = RegExp(r'[^\s\-–]+');

  /// Splits [line] into runs of digit tokens.
  ///
  /// A run ends at any word that isn't digits. Stray border characters
  /// between groups (such as a lone `|`) don't end a run.
  List<List<DigitToken>> segments(OcrLine line, int lineIndex) {
    final words = <_Word>[
      for (final match in _words.allMatches(line.text))
        _classify(line, lineIndex, match.start, match.end),
    ];
    final hasStrongToken = words.any((word) => word.kind == _Kind.strong);

    final result = <List<DigitToken>>[];
    var current = <DigitToken>[];
    for (final word in words) {
      switch (word.kind) {
        case _Kind.ignorable:
          continue;
        case _Kind.strong:
          current.add(word.token!);
        case _Kind.weak when hasStrongToken:
          current.add(word.token!);
        case _Kind.weak || _Kind.breaker:
          if (current.isNotEmpty) result.add(current);
          current = [];
      }
    }
    if (current.isNotEmpty) result.add(current);
    return result;
  }

  _Word _classify(OcrLine line, int lineIndex, int wordStart, int wordEnd) {
    final text = line.text;
    var start = wordStart;
    var end = wordEnd;
    while (start < end && _edgePunctuation.contains(text[start])) {
      start++;
    }
    while (end > start && _edgePunctuation.contains(text[end - 1])) {
      end--;
    }
    final core = text.substring(start, end);
    if (core.isEmpty ||
        (core.length <= 2 && core.split('').every(_ambiguousEdges.contains))) {
      return const _Word(_Kind.ignorable);
    }

    final full = _repair(core);
    if (full == null) return const _Word(_Kind.breaker);
    final realDigits = core.split('').where(_isDigit).length;
    if (realDigits == 0) return const _Word(_Kind.breaker);

    NormalizedRect boxOf(int from, int to) =>
        line.box.sliceHorizontally(from / text.length, to / text.length);

    final leadAmbiguous = _ambiguousEdges.contains(core[0]);
    final trailAmbiguous = _ambiguousEdges.contains(core[core.length - 1]);
    final readings = <DigitReading>[];
    void addReading(int dropLead, int dropTrail) {
      final from = dropLead;
      final to = core.length - dropTrail;
      if (to - from < 3) return;
      final repaired = _repair(core.substring(from, to))!;
      if (readings.any((reading) => reading.digits == repaired.digits)) return;
      readings.add(
        DigitReading(
          repaired.digits,
          box: boxOf(start + from, start + to),
          repairs: repaired.repairs,
          strips: dropLead + dropTrail,
        ),
      );
    }

    addReading(0, 0);
    if (leadAmbiguous) addReading(1, 0);
    if (trailAmbiguous) addReading(0, 1);
    if (leadAmbiguous && trailAmbiguous) addReading(1, 1);
    if (readings.isEmpty) return const _Word(_Kind.breaker);

    return _Word(
      realDigits * 2 >= core.length ? _Kind.strong : _Kind.weak,
      DigitToken(
        lineIndex: lineIndex,
        box: boxOf(start, end),
        coreBox: boxOf(
          start + (leadAmbiguous && core.length > 4 ? 1 : 0),
          end - (trailAmbiguous && core.length > 4 ? 1 : 0),
        ),
        charCount: core.length,
        confidence: line.confidence,
        readings: readings,
      ),
    );
  }

  static bool _isDigit(String char) {
    final unit = char.codeUnitAt(0);
    return unit >= 0x30 && unit <= 0x39;
  }

  static ({String digits, int repairs})? _repair(String text) {
    final buffer = StringBuffer();
    var count = 0;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (_isDigit(char)) {
        buffer.write(char);
      } else if (repairs[char] case final digit?) {
        buffer.write(digit);
        count++;
      } else {
        return null;
      }
    }
    return (digits: buffer.toString(), repairs: count);
  }
}

enum _Kind {
  /// Mostly real digits.
  strong,

  /// Mostly repaired letters. Kept only next to strong tokens.
  weak,

  /// A stray border character.
  ignorable,

  /// Anything else; it ends a run of digit groups.
  breaker,
}

final class _Word {
  const _Word(this.kind, [this.token]);

  final _Kind kind;
  final DigitToken? token;
}
