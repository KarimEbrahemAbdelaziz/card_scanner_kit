import 'dart:collection';

/// Locks a field once enough recent reads agree.
///
/// A single camera frame can be misread. The voter keeps the last [window]
/// reads and locks the first value that appears [threshold] times among
/// them. A locked value never changes until [reset].
final class FieldVoter<T extends Object> {
  /// Creates a voter.
  ///
  /// [window] defaults to twice the [threshold], and at least 6.
  FieldVoter({required this.threshold, int? window})
    : window = window ?? (threshold * 2 < 6 ? 6 : threshold * 2) {
    if (threshold < 1) {
      throw ArgumentError.value(threshold, 'threshold', 'Must be at least 1');
    }
    if (this.window < threshold) {
      throw ArgumentError.value(window, 'window', 'Must be ≥ threshold');
    }
  }

  /// How many agreeing reads lock the field.
  final int threshold;

  /// How many recent reads are remembered.
  final int window;

  final Queue<T> _reads = Queue();
  T? _locked;

  /// The locked value, or null until the field locks.
  T? get locked => _locked;

  /// Whether the field has locked.
  bool get isLocked => _locked != null;

  /// The locked value, or the value with the most recent votes.
  ///
  /// Ties go to the value read most recently.
  T? get leader {
    if (_locked != null) return _locked;
    T? best;
    var bestVotes = 0;
    for (final value in _reads.toList().reversed) {
      final votes = votesFor(value);
      if (votes > bestVotes) {
        best = value;
        bestVotes = votes;
      }
    }
    return best;
  }

  /// How many remembered reads equal [value].
  int votesFor(T value) => _reads.where((read) => read == value).length;

  /// Records a read. Returns true if this read locked the field.
  bool add(T value) {
    _reads.addLast(value);
    if (_reads.length > window) _reads.removeFirst();
    if (_locked != null) return false;
    if (votesFor(value) < threshold) return false;
    _locked = value;
    return true;
  }

  /// Forgets every read and unlocks the field.
  void reset() {
    _reads.clear();
    _locked = null;
  }
}
