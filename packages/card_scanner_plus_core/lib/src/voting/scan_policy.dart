import '../model/enums.dart';
import 'scan_progress.dart';

/// Decides when a scan is complete.
///
/// Implement this for custom rules, such as finishing as soon as the number
/// locks.
abstract interface class ScanPolicy {
  /// Whether the scan is complete, given its [progress] at time [now]
  /// (relative to the start of the scan).
  bool isComplete(ScanProgress progress, Duration now);
}

/// Completes once the [required] fields lock, then waits up to
/// [gracePeriod] for the [optional] ones.
///
/// Fields in neither set are ignored. The number is always required.
final class RequiredFieldsPolicy implements ScanPolicy {
  /// Creates a policy. By default the number is required and the expiry date
  /// and name get 1.5 seconds to lock after it.
  const RequiredFieldsPolicy({
    this.required = const {CardField.number},
    this.optional = const {CardField.expiry, CardField.holderName},
    this.gracePeriod = const Duration(milliseconds: 1500),
  });

  /// Fields that must lock.
  final Set<CardField> required;

  /// Fields worth waiting [gracePeriod] for.
  final Set<CardField> optional;

  /// How long to wait for [optional] fields after the [required] ones lock.
  final Duration gracePeriod;

  @override
  bool isComplete(ScanProgress progress, Duration now) {
    final fields = {CardField.number, ...required};
    Duration? requiredLockedAt;
    for (final field in fields) {
      final lockedAt = progress.lockedAt(field);
      if (lockedAt == null) return false;
      if (requiredLockedAt == null || lockedAt > requiredLockedAt) {
        requiredLockedAt = lockedAt;
      }
    }
    final waiting = optional
        .difference(fields)
        .where((field) => !progress.isLocked(field));
    if (waiting.isEmpty) return true;
    return now - requiredLockedAt! >= gracePeriod;
  }
}
