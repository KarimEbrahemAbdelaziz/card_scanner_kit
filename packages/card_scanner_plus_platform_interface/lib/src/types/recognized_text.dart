import 'package:flutter/foundation.dart';

import '../wire.dart';
import 'normalized_box.dart';

/// One line of text the platform recognized.
@immutable
final class RecognizedTextLine {
  /// Creates a line.
  const RecognizedTextLine(this.text, this.box, {this.confidence});

  /// Decodes `{text, box, confidence?}`.
  factory RecognizedTextLine.fromWire(Object? value) {
    final map = wireMap(value, 'RecognizedTextLine');
    return RecognizedTextLine(
      wireString(map, 'text'),
      NormalizedBox.fromWire(map['box']),
      confidence: wireOptionalDouble(map, 'confidence'),
    );
  }

  /// The text exactly as recognized.
  final String text;

  /// Where the line sits in the upright image.
  final NormalizedBox box;

  /// The recognizer's confidence from 0 to 1, or null if it reports none.
  final double? confidence;

  /// Encodes as `{text, box, confidence?}`.
  Map<String, Object?> toWire() => {
    'text': text,
    'box': box.toWire(),
    if (confidence != null) 'confidence': confidence,
  };

  @override
  bool operator ==(Object other) =>
      other is RecognizedTextLine &&
      other.text == text &&
      other.box == box &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(text, box, confidence);

  /// Describes the line with digits masked, so logs never hold a card
  /// number.
  @override
  String toString() =>
      'RecognizedTextLine("${text.replaceAll(RegExp('[0-9]'), '•')}", $box)';
}

/// The text recognized in one camera frame or one still image.
@immutable
final class RecognizedTextFrame {
  /// Creates a frame.
  const RecognizedTextFrame({
    required this.lines,
    this.imageWidth = 0,
    this.imageHeight = 0,
    this.timestamp = Duration.zero,
    this.recognitionTime,
  });

  /// Decodes `{lines, imageWidth?, imageHeight?, timestampMs?,
  /// recognitionMs?}`.
  ///
  /// This is also the format of the recorded fixtures in
  /// `card_scanner_plus_core`, so recordings can be replayed directly.
  factory RecognizedTextFrame.fromWire(Object? value) {
    final map = wireMap(value, 'RecognizedTextFrame');
    final recognitionMs = map['recognitionMs'];
    return RecognizedTextFrame(
      lines: [
        for (final line in wireList(map['lines'], 'lines'))
          RecognizedTextLine.fromWire(line),
      ],
      imageWidth: wireInt(map, 'imageWidth', fallback: 0),
      imageHeight: wireInt(map, 'imageHeight', fallback: 0),
      timestamp: Duration(
        milliseconds: wireInt(map, 'timestampMs', fallback: 0),
      ),
      recognitionTime: recognitionMs == null
          ? null
          : Duration(milliseconds: wireInt(map, 'recognitionMs')),
    );
  }

  /// Every recognized line, in no particular order.
  final List<RecognizedTextLine> lines;

  /// The width of the upright image the boxes refer to, in pixels, or 0 if
  /// unknown.
  final int imageWidth;

  /// The height of the upright image the boxes refer to, in pixels, or 0 if
  /// unknown.
  final int imageHeight;

  /// When the frame was captured, relative to the start of the session.
  final Duration timestamp;

  /// How long text recognition took, if the platform measured it.
  final Duration? recognitionTime;

  /// Encodes as a wire map.
  Map<String, Object?> toWire() => {
    'lines': [for (final line in lines) line.toWire()],
    'imageWidth': imageWidth,
    'imageHeight': imageHeight,
    'timestampMs': timestamp.inMilliseconds,
    if (recognitionTime != null)
      'recognitionMs': recognitionTime!.inMilliseconds,
  };

  @override
  bool operator ==(Object other) =>
      other is RecognizedTextFrame &&
      listEquals(other.lines, lines) &&
      other.imageWidth == imageWidth &&
      other.imageHeight == imageHeight &&
      other.timestamp == timestamp &&
      other.recognitionTime == recognitionTime;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(lines),
    imageWidth,
    imageHeight,
    timestamp,
    recognitionTime,
  );

  @override
  String toString() =>
      'RecognizedTextFrame(${lines.length} lines, $imageWidth×$imageHeight, '
      'at ${timestamp.inMilliseconds} ms)';
}
