import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';

import 'card_scan_error.dart';
import 'scan_session.dart';

/// What a `CardScannerController` is doing.
///
/// ```text
/// idle → requestingPermission → starting → scanning ⇄ paused
///                                             ↓
///                                   completed │ failed
/// ```
///
/// A sealed type, so a `switch` can handle every case. [preview] is set
/// whenever the camera runs, including after a scan completes, so the
/// camera image can stay on screen.
@immutable
sealed class CardScanState {
  const CardScanState();

  /// The camera preview, while the camera runs.
  ScannerPreview? get preview => null;

  /// The voting state, while a scan is in progress or paused.
  ScanProgress? get progress => null;
}

/// The camera is off. The initial state, and the state after `stop()`.
final class CardScanIdle extends CardScanState {
  /// Creates the state.
  const CardScanIdle();

  @override
  String toString() => 'CardScanIdle()';
}

/// Checking camera permission, and asking for it if the system allows.
final class CardScanRequestingPermission extends CardScanState {
  /// Creates the state.
  const CardScanRequestingPermission();

  @override
  String toString() => 'CardScanRequestingPermission()';
}

/// Permission is granted and the camera is starting.
final class CardScanStarting extends CardScanState {
  /// Creates the state.
  const CardScanStarting();

  @override
  String toString() => 'CardScanStarting()';
}

/// The camera runs and frames are being read.
final class CardScanScanning extends CardScanState {
  /// Creates the state.
  const CardScanScanning({
    required this.preview,
    required this.progress,
    this.lastStep,
    this.interrupted = false,
  });

  @override
  final ScannerPreview preview;

  @override
  final ScanProgress progress;

  /// What the latest frame contained, for diagnostics and debug overlays.
  /// Null until the first frame arrives.
  final ScanStep? lastStep;

  /// Whether the system interrupted the camera, for example because another
  /// app took it. Frames resume on their own.
  final bool interrupted;

  @override
  String toString() =>
      'CardScanScanning($progress${interrupted ? ', interrupted' : ''})';
}

/// The camera runs, but frames aren't read until `resume()`.
final class CardScanPaused extends CardScanState {
  /// Creates the state.
  const CardScanPaused({required this.preview, required this.progress});

  @override
  final ScannerPreview preview;

  @override
  final ScanProgress progress;

  @override
  String toString() => 'CardScanPaused($progress)';
}

/// A card was read. Recognition is paused; the camera keeps running until
/// `stop()`, so `reset()` can scan another card right away.
final class CardScanCompleted extends CardScanState {
  /// Creates the state.
  const CardScanCompleted(this.card, {this.preview});

  /// The card.
  final ScannedCard card;

  @override
  final ScannerPreview? preview;

  @override
  String toString() => 'CardScanCompleted($card)';
}

/// The scan failed.
///
/// When the scan itself failed ([CardScanTimeout], [CardScanCardExpired]),
/// the camera keeps running with recognition paused, so [preview] is set
/// and `reset()` scans again. When the camera failed or permission is
/// missing, [preview] is null and `start()` tries again.
final class CardScanFailed extends CardScanState {
  /// Creates the state.
  const CardScanFailed(this.error, {this.preview});

  /// Why the scan failed.
  final CardScanError error;

  @override
  final ScannerPreview? preview;

  @override
  String toString() => 'CardScanFailed($error)';
}
