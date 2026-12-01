import 'package:flutter/foundation.dart';

import '../wire.dart';
import 'card_scanner_exception.dart';
import 'recognized_text.dart';

/// Why a running session stopped delivering frames for a while.
enum ScannerInterruptionReason {
  /// The app moved to the background.
  background,

  /// Another app took the camera.
  cameraInUse,

  /// The system is under pressure, for example the device is too hot.
  systemPressure,

  /// Any other reason.
  unknown;

  /// Decodes a wire name. Unknown names read as [unknown].
  static ScannerInterruptionReason fromWire(Object? value) =>
      values.asNameMap()[value] ?? unknown;
}

/// Something that happened in a running scanning session.
///
/// On the wire every event is a map with a `type`: `frame`, `interrupted`,
/// `resumed` or `error`.
@immutable
sealed class ScannerEvent {
  const ScannerEvent();

  /// Decodes a wire event, or returns null for an unknown `type` so newer
  /// platform code can add event types.
  static ScannerEvent? fromWire(Object? value) {
    final map = wireMap(value, 'ScannerEvent');
    return switch (map['type']) {
      'frame' => RecognizedTextEvent(
        RecognizedTextFrame.fromWire(map['frame']),
      ),
      'interrupted' => ScannerInterruptedEvent(
        ScannerInterruptionReason.fromWire(map['reason']),
      ),
      'resumed' => const ScannerResumedEvent(),
      'error' => ScannerErrorEvent(
        CardScannerException(
          ScannerErrorCode.fromWire(map['code']),
          map['message'] is String ? map['message']! as String : null,
        ),
      ),
      _ => null,
    };
  }

  /// Encodes as a wire map.
  Map<String, Object?> toWire();
}

/// Text was recognized in a camera frame.
final class RecognizedTextEvent extends ScannerEvent {
  /// Creates the event.
  const RecognizedTextEvent(this.frame);

  /// The recognized text.
  final RecognizedTextFrame frame;

  @override
  Map<String, Object?> toWire() => {'type': 'frame', 'frame': frame.toWire()};

  @override
  bool operator ==(Object other) =>
      other is RecognizedTextEvent && other.frame == frame;

  @override
  int get hashCode => frame.hashCode;

  @override
  String toString() => 'RecognizedTextEvent($frame)';
}

/// The session stopped delivering frames, for example because another app
/// took the camera. A [ScannerResumedEvent] follows when frames return.
final class ScannerInterruptedEvent extends ScannerEvent {
  /// Creates the event.
  const ScannerInterruptedEvent(this.reason);

  /// Why the session was interrupted.
  final ScannerInterruptionReason reason;

  @override
  Map<String, Object?> toWire() => {
    'type': 'interrupted',
    'reason': reason.name,
  };

  @override
  bool operator ==(Object other) =>
      other is ScannerInterruptedEvent && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'ScannerInterruptedEvent(${reason.name})';
}

/// The session delivers frames again after an interruption.
final class ScannerResumedEvent extends ScannerEvent {
  /// Creates the event.
  const ScannerResumedEvent();

  @override
  Map<String, Object?> toWire() => {'type': 'resumed'};

  @override
  bool operator ==(Object other) => other is ScannerResumedEvent;

  @override
  int get hashCode => (ScannerResumedEvent).hashCode;

  @override
  String toString() => 'ScannerResumedEvent()';
}

/// The session failed. The platform stops the session after sending it.
final class ScannerErrorEvent extends ScannerEvent {
  /// Creates the event.
  const ScannerErrorEvent(this.error);

  /// What went wrong.
  final CardScannerException error;

  @override
  Map<String, Object?> toWire() => {
    'type': 'error',
    'code': error.code.name,
    if (error.message != null) 'message': error.message,
  };

  @override
  bool operator ==(Object other) =>
      other is ScannerErrorEvent && other.error == error;

  @override
  int get hashCode => error.hashCode;

  @override
  String toString() => 'ScannerErrorEvent($error)';
}
