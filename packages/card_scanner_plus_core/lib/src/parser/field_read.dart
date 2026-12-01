import '../geometry/normalized_rect.dart';
import '../model/card_number.dart';
import '../model/enums.dart';

/// A field value read from a single frame, with how sure the parser is.
class FieldRead<T extends Object> {
  /// Creates a read of [value] found at [boxes].
  const FieldRead(
    this.value, {
    required this.confidence,
    this.boxes = const [],
  });

  /// The value that was read.
  final T value;

  /// How sure the parser is, from 0 to 1.
  final double confidence;

  /// Where the value was found, in reading order.
  final List<NormalizedRect> boxes;

  /// The box around everything in [boxes], or null if there are none.
  NormalizedRect? get box => boxes.isEmpty ? null : NormalizedRect.union(boxes);

  @override
  String toString() =>
      'FieldRead($value, confidence ${confidence.toStringAsFixed(2)})';
}

/// A card number read from a single frame.
final class NumberRead extends FieldRead<CardNumber> {
  /// Creates a number read. [boxes] holds one box per printed digit group.
  const NumberRead(
    super.value, {
    required super.confidence,
    required super.boxes,
    required this.layout,
  });

  /// How the digit groups were arranged.
  final CardNumberLayout layout;

  @override
  String toString() =>
      'NumberRead($value, ${layout.name}, '
      'confidence ${confidence.toStringAsFixed(2)})';
}
