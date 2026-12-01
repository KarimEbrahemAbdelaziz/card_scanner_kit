import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';

/// Why a scan failed.
///
/// A sealed type, so a `switch` can handle every case:
///
/// ```dart
/// switch (error) {
///   case CardScanPermissionDenied(:final permanently): …
///   case CardScanTimeout(): …
///   …
/// }
/// ```
///
/// [message] is for logs and developers, not for users; the default UI
/// shows text from `CardScannerStrings` instead.
@immutable
sealed class CardScanError implements Exception {
  const CardScanError([this.message]);

  /// Converts a platform failure.
  factory CardScanError.fromPlatform(CardScannerException exception) {
    final message = exception.message;
    return switch (exception.code) {
      ScannerErrorCode.permissionDenied => CardScanPermissionDenied(
        message: message,
      ),
      ScannerErrorCode.permissionRestricted => CardScanPermissionRestricted(
        message,
      ),
      ScannerErrorCode.cameraUnavailable => CardScanCameraUnavailable(message),
      ScannerErrorCode.unsupported => CardScanUnsupported(message),
      ScannerErrorCode.invalidImage => CardScanInvalidImage(message),
      ScannerErrorCode.notStarted ||
      ScannerErrorCode.recognitionFailed ||
      ScannerErrorCode.unknown => CardScanUnknownError(
        message ?? exception.code.name,
        exception,
      ),
    };
  }

  /// A description for logs, or null.
  final String? message;

  /// The error's short name, as used in [toString].
  String get name;

  @override
  String toString() => message == null ? name : '$name: $message';
}

/// The user didn't allow camera access.
final class CardScanPermissionDenied extends CardScanError {
  /// Creates the error.
  const CardScanPermissionDenied({this.permanently = false, String? message})
    : super(message);

  /// Whether only the system Settings app can grant access now. When
  /// false, starting again shows the system prompt.
  final bool permanently;

  @override
  String get name =>
      permanently ? 'permissionPermanentlyDenied' : 'permissionDenied';
}

/// A device policy, such as parental controls, blocks the camera. The user
/// can't change this.
final class CardScanPermissionRestricted extends CardScanError {
  /// Creates the error.
  const CardScanPermissionRestricted([super.message]);

  @override
  String get name => 'permissionRestricted';
}

/// There is no usable camera, or another app is using it.
final class CardScanCameraUnavailable extends CardScanError {
  /// Creates the error.
  const CardScanCameraUnavailable([super.message]);

  @override
  String get name => 'cameraUnavailable';
}

/// The scan didn't complete within `CardScanOptions.timeout`.
final class CardScanTimeout extends CardScanError {
  /// Creates the error.
  const CardScanTimeout(this.after) : super(null);

  /// The timeout that elapsed.
  final Duration after;

  @override
  String get name => 'timeout';

  @override
  String toString() => 'timeout after ${after.inMilliseconds} ms';
}

/// The scanned card has expired, and `CardScanOptions.acceptExpired` is
/// false.
final class CardScanCardExpired extends CardScanError {
  /// Creates the error.
  const CardScanCardExpired(this.card) : super(null);

  /// The expired card.
  final ScannedCard card;

  @override
  String get name => 'cardExpired';

  @override
  String toString() => 'cardExpired: ${card.expiry}';
}

/// A still image showed no card number, or not every required field.
final class CardScanNotFound extends CardScanError {
  /// Creates the error.
  const CardScanNotFound(this.missing) : super(null);

  /// The required fields that couldn't be read.
  final Set<CardField> missing;

  @override
  String get name => 'notFound';

  @override
  String toString() => 'notFound: ${missing.map((field) => field.name)}';
}

/// A still image couldn't be decoded.
final class CardScanInvalidImage extends CardScanError {
  /// Creates the error.
  const CardScanInvalidImage([super.message]);

  @override
  String get name => 'invalidImage';
}

/// The device or platform can't scan cards.
final class CardScanUnsupported extends CardScanError {
  /// Creates the error.
  const CardScanUnsupported([super.message]);

  @override
  String get name => 'unsupported';
}

/// Anything else, for example text recognition failing.
final class CardScanUnknownError extends CardScanError {
  /// Creates the error.
  const CardScanUnknownError([super.message, this.cause]);

  /// The underlying failure, if any.
  final Object? cause;

  @override
  String get name => 'unknown';
}
