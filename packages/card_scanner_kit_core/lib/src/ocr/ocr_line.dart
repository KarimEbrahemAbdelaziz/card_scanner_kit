import '../geometry/normalized_rect.dart';

/// One line of text found by the platform's text recognizer.
///
/// This is the parser's only input. iOS (Vision) and Android (ML Kit) both
/// produce it, so the same card logic runs on both platforms.
final class OcrLine {
  /// Creates a recognized line.
  const OcrLine(this.text, this.box, {this.confidence = 1});

  /// Reads a line written by [toJson].
  factory OcrLine.fromJson(Map<String, Object?> json) {
    if (json case {'text': final String text, 'box': final Object box}) {
      final confidence = json['confidence'];
      return OcrLine(
        text,
        NormalizedRect.fromJson(box),
        confidence: confidence is num ? confidence.toDouble() : 1,
      );
    }
    throw FormatException('Expected {text, box, confidence?}', json);
  }

  /// The recognized text, exactly as the recognizer returned it.
  final String text;

  /// Where the line sits in the upright image, in normalized coordinates.
  final NormalizedRect box;

  /// The recognizer's confidence from 0 to 1, or 1 when it reports none.
  final double confidence;

  /// Writes this line as JSON, for recorded test fixtures.
  Map<String, Object?> toJson() => {
    'text': text,
    'box': box.toJson(),
    'confidence': confidence,
  };

  @override
  bool operator ==(Object other) =>
      other is OcrLine &&
      other.text == text &&
      other.box == box &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(text, box, confidence);

  /// Describes the line with every digit masked, so logs never contain a
  /// card number.
  @override
  String toString() =>
      'OcrLine("${text.replaceAll(RegExp('[0-9]'), '•')}", $box)';
}
