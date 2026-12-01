import '../model/card_expiry.dart';
import '../model/card_number.dart';
import '../model/enums.dart';
import '../parser/card_text_parser.dart';
import '../parser/field_read.dart';
import 'field_voter.dart';
import 'scan_progress.dart';

/// How many agreeing frames lock each field.
final class VotingThresholds {
  /// Creates thresholds. The defaults: number 3 (5 in lenient mode),
  /// expiry 3, name 5.
  const VotingThresholds({
    this.number = 3,
    this.lenientNumber = 5,
    this.expiry = 3,
    this.holderName = 5,
    this.window = 10,
  });

  /// Agreeing reads that lock the number in strict mode.
  final int number;

  /// Agreeing reads that lock the number in lenient mode, where the Luhn
  /// check can't catch misreads.
  final int lenientNumber;

  /// Agreeing reads that lock the expiry date.
  final int expiry;

  /// Agreeing reads that lock the cardholder name.
  final int holderName;

  /// How many recent reads each field remembers.
  final int window;

  /// The number threshold for [validation].
  int numberFor(CardValidation validation) => switch (validation) {
    CardValidation.strict => number,
    CardValidation.lenient => lenientNumber,
  };
}

/// Combines per-frame parse results into locked fields.
///
/// ```dart
/// final aggregator = CardScanAggregator();
/// for (final frame in frames) {
///   final progress = aggregator.add(parser.parse(frame.lines), at: frame.timestamp);
///   if (policy.isComplete(progress, frame.timestamp)) {
///     return progress.toScannedCard();
///   }
/// }
/// ```
final class CardScanAggregator {
  /// Creates an aggregator.
  CardScanAggregator({
    this.thresholds = const VotingThresholds(),
    this.validation = CardValidation.strict,
  }) : _number = _Field(thresholds.numberFor(validation), thresholds.window),
       _expiry = _Field(thresholds.expiry, thresholds.window),
       _holderName = _Field(thresholds.holderName, thresholds.window);

  /// How many agreeing frames lock each field.
  final VotingThresholds thresholds;

  /// The validation mode, which picks the number threshold.
  final CardValidation validation;

  final _Field<CardNumber> _number;
  final _Field<CardExpiry> _expiry;
  final _Field<String> _holderName;
  final Map<CardNumber, Map<CardNumberLayout, int>> _layouts = {};

  /// Adds the result of one frame captured at [at], relative to the start of
  /// the scan, and returns the updated progress.
  ScanProgress add(CardParseResult result, {required Duration at}) {
    if (result.number case final read?) {
      _number.add(read, at);
      final counts = _layouts.putIfAbsent(read.value, () => {});
      counts[read.layout] = (counts[read.layout] ?? 0) + 1;
    }
    if (result.expiry case final read?) _expiry.add(read, at);
    if (result.holderName case final read?) _holderName.add(read, at);
    return progress;
  }

  /// The current voting state.
  ScanProgress get progress {
    final number = _number.progress;
    final counts = number.value == null ? null : _layouts[number.value];
    return ScanProgress(
      number: number,
      expiry: _expiry.progress,
      holderName: _holderName.progress,
      layout: counts == null || counts.isEmpty
          ? null
          : (counts.entries.toList()..sort((a, b) => b.value - a.value))
                .first
                .key,
    );
  }

  /// Forgets every read, for example when the user points at another card.
  void reset() {
    _number.reset();
    _expiry.reset();
    _holderName.reset();
    _layouts.clear();
  }
}

/// One field's voter, plus the confidence of each value's reads and when the
/// field locked.
final class _Field<T extends Object> {
  _Field(int threshold, int window)
    : _voter = FieldVoter(
        threshold: threshold,
        window: window < threshold ? threshold : window,
      );

  final FieldVoter<T> _voter;
  final Map<T, ({double sum, int count})> _confidence = {};
  Duration? _lockedAt;

  void add(FieldRead<T> read, Duration at) {
    final previous = _confidence[read.value] ?? (sum: 0.0, count: 0);
    _confidence[read.value] = (
      sum: previous.sum + read.confidence,
      count: previous.count + 1,
    );
    if (_voter.add(read.value)) _lockedAt = at;
  }

  FieldProgress<T> get progress {
    final value = _voter.leader;
    final confidence = value == null ? null : _confidence[value];
    return FieldProgress(
      threshold: _voter.threshold,
      value: value,
      votes: value == null ? 0 : _voter.votesFor(value),
      confidence: confidence == null ? 0 : confidence.sum / confidence.count,
      lockedAt: _lockedAt,
    );
  }

  void reset() {
    _voter.reset();
    _confidence.clear();
    _lockedAt = null;
  }
}
