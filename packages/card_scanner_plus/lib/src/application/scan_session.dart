import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';

/// Converts a recognized platform line into the parser's input.
extension RecognizedTextLineConversion on RecognizedTextLine {
  /// This line as an [OcrLine]. A missing confidence reads as 1.
  OcrLine toOcrLine() => OcrLine(
    text,
    NormalizedRect(
      left: box.left,
      top: box.top,
      width: box.width,
      height: box.height,
    ),
    confidence: confidence ?? 1,
  );
}

/// What one frame changed in a [ScanSession].
final class ScanStep {
  /// Creates a step.
  const ScanStep({
    required this.frame,
    required this.lines,
    required this.result,
    required this.progress,
    this.card,
  });

  /// The frame as the platform sent it.
  final RecognizedTextFrame frame;

  /// The frame's lines, as the parser saw them.
  final List<OcrLine> lines;

  /// What the parser found in this frame alone.
  final CardParseResult result;

  /// The voting state after this frame.
  final ScanProgress progress;

  /// The scanned card, once the scan is complete.
  final ScannedCard? card;

  /// Whether the scan completed with this frame.
  bool get isComplete => card != null;
}

/// Turns recognized frames into a scanned card: parses each frame, votes
/// across frames, and asks the [policy] whether the scan is complete.
///
/// It holds no platform resources, so it is cheap to create and easy to
/// test: feed it frames with [add] and read the returned [ScanStep].
final class ScanSession {
  /// Creates a session. The voting uses the [parser]'s validation mode.
  ScanSession({
    this.parser = const CardTextParser(),
    VotingThresholds thresholds = const VotingThresholds(),
    this.policy = const RequiredFieldsPolicy(),
    DateTime Function()? clock,
  }) : _aggregator = CardScanAggregator(
         thresholds: thresholds,
         validation: parser.validation,
       ),
       _clock = clock ?? DateTime.now;

  /// Parses each frame.
  final CardTextParser parser;

  /// Decides when the scan is complete.
  final ScanPolicy policy;

  final CardScanAggregator _aggregator;
  final DateTime Function() _clock;

  /// The voting state so far.
  ScanProgress get progress => _aggregator.progress;

  /// Adds one frame and returns what it changed.
  ScanStep add(RecognizedTextFrame frame) {
    final lines = [for (final line in frame.lines) line.toOcrLine()];
    final result = parser.parse(lines, now: _clock());
    final progress = _aggregator.add(result, at: frame.timestamp);
    final complete = policy.isComplete(progress, frame.timestamp);
    return ScanStep(
      frame: frame,
      lines: lines,
      result: result,
      progress: progress,
      card: complete ? progress.toScannedCard() : null,
    );
  }

  /// Forgets every frame, for example to scan another card.
  void reset() => _aggregator.reset();
}
