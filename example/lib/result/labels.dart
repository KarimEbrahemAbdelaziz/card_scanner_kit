import 'package:card_scanner_plus/card_scanner_plus.dart';

/// Human-readable names for the library's enums.
extension CardNumberLayoutLabel on CardNumberLayout {
  String get label => switch (this) {
    CardNumberLayout.row => 'Single row',
    CardNumberLayout.column => 'Single column',
    CardNumberLayout.grid => '2 × 2',
  };
}

/// A short user-facing explanation of a scan failure.
extension CardScanErrorLabel on CardScanError {
  String get label => switch (this) {
    CardScanPermissionDenied() => 'Camera access is needed to scan cards.',
    CardScanPermissionRestricted() => 'A device policy blocks the camera.',
    CardScanCameraUnavailable() => 'The camera is unavailable right now.',
    CardScanTimeout(:final after) =>
      'No card was read within ${after.inSeconds} seconds.',
    CardScanCardExpired(:final card) => 'This card expired (${card.expiry}).',
    CardScanNotFound() => 'No card number was found in this photo.',
    CardScanInvalidImage() => 'This file could not be opened as an image.',
    CardScanUnsupported() => 'This device can’t scan cards.',
    CardScanUnknownError() => 'Something went wrong. Please try again.',
  };
}
