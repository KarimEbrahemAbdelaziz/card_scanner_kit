import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Why a platform call failed.
///
/// On the wire it is the `code` of a platform error, for example
/// `"permissionDenied"`.
enum ScannerErrorCode {
  /// The user denied camera access.
  permissionDenied,

  /// A device policy blocks the camera.
  permissionRestricted,

  /// There is no usable camera, or another app is using it.
  cameraUnavailable,

  /// The device or platform can't do this, for example a torch on a camera
  /// without one, or any call on a platform without an implementation.
  unsupported,

  /// The call needs a running session.
  notStarted,

  /// The still image couldn't be decoded.
  invalidImage,

  /// Text recognition failed.
  recognitionFailed,

  /// Anything else.
  unknown;

  /// Decodes a wire code. Unknown codes read as [unknown].
  static ScannerErrorCode fromWire(Object? value) =>
      values.asNameMap()[value] ?? unknown;
}

/// A failure reported by the platform implementation.
@immutable
final class CardScannerException implements Exception {
  /// Creates an exception.
  const CardScannerException(this.code, [this.message, this.details]);

  /// Converts a [PlatformException] whose `code` is a [ScannerErrorCode]
  /// wire name.
  factory CardScannerException.fromPlatformException(
    PlatformException exception,
  ) => CardScannerException(
    ScannerErrorCode.fromWire(exception.code),
    exception.message,
    exception.details,
  );

  /// Why the call failed.
  final ScannerErrorCode code;

  /// A human-readable explanation, for logs.
  final String? message;

  /// Extra platform-specific information.
  final Object? details;

  @override
  bool operator ==(Object other) =>
      other is CardScannerException &&
      other.code == code &&
      other.message == message &&
      other.details == details;

  @override
  int get hashCode => Object.hash(code, message, details);

  @override
  String toString() =>
      'CardScannerException(${code.name}${message == null ? '' : ': $message'})';
}
