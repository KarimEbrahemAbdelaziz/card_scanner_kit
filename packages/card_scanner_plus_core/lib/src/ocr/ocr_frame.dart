import 'ocr_line.dart';

/// The text recognized in one camera frame.
final class OcrFrame {
  /// Creates a frame.
  const OcrFrame({required this.lines, this.timestamp = Duration.zero});

  /// Reads a frame written by [toJson].
  factory OcrFrame.fromJson(Map<String, Object?> json) {
    if (json case {'lines': final List<Object?> lines}) {
      final timestampMs = json['timestampMs'];
      return OcrFrame(
        lines: [
          for (final line in lines)
            if (line is Map<String, Object?>)
              OcrLine.fromJson(line)
            else
              throw FormatException('Expected a line object', line),
        ],
        timestamp: Duration(
          milliseconds: timestampMs is num ? timestampMs.round() : 0,
        ),
      );
    }
    throw FormatException('Expected {lines, timestampMs?}', json);
  }

  /// Every line found in the frame, in no particular order.
  final List<OcrLine> lines;

  /// When the frame was captured, relative to the start of the scan.
  final Duration timestamp;

  /// Writes this frame as JSON, for recorded test fixtures.
  Map<String, Object?> toJson() => {
    'timestampMs': timestamp.inMilliseconds,
    'lines': [for (final line in lines) line.toJson()],
  };

  @override
  String toString() =>
      'OcrFrame(${lines.length} lines at ${timestamp.inMilliseconds} ms)';
}
