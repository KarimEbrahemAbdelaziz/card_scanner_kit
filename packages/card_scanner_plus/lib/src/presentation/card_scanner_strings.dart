import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:flutter/foundation.dart';

/// Every piece of text the default scanner UI shows or announces.
///
/// The defaults are English. Override any of them, for example to
/// translate:
///
/// ```dart
/// CardScanner.scan(
///   context,
///   strings: const CardScannerStrings(
///     title: 'Escanear tarjeta',
///     hint: 'Coloca la tarjeta dentro del marco',
///   ),
/// );
/// ```
@immutable
final class CardScannerStrings {
  /// Creates strings. Every argument has an English default.
  const CardScannerStrings({
    this.title = 'Scan card',
    this.close = 'Close',
    this.torchOn = 'Turn torch on',
    this.torchOff = 'Turn torch off',
    this.portraitCard = 'Switch to a vertical card',
    this.landscapeCard = 'Switch to a horizontal card',
    this.hint = 'Fit the card inside the frame',
    this.hintPortrait = 'Fit the vertical card inside the frame',
    this.hintHoldStill = 'Hold still…',
    this.hintNumberRead = 'Number read. Hold still for the rest…',
    this.hintInterrupted = 'Camera paused',
    this.hintPaused = 'Scanning paused',
    this.hintCompleted = 'Card scanned',
    this.starting = 'Starting the camera…',
    this.cardGuide = 'Card frame',
    this.fieldNumber = 'Card number',
    this.fieldExpiry = 'Expiry date',
    this.fieldHolderName = 'Cardholder name',
    this.fieldNotRead = 'not read yet',
    this.fieldRead = 'read',
    this.numberEnding = 'ending',
    this.numberReadAnnouncement = 'Card number read',
    this.expiryReadAnnouncement = 'Expiry date read',
    this.holderNameReadAnnouncement = 'Cardholder name read',
    this.completedAnnouncement = 'Card scanned',
    this.permissionTitle = 'Camera access needed',
    this.permissionMessage =
        'The camera reads your card on this device. Nothing is uploaded.',
    this.permissionAction = 'Allow camera',
    this.permissionDeniedTitle = 'Camera access is off',
    this.permissionDeniedMessage =
        'Allow camera access in Settings to scan your card.',
    this.openSettings = 'Open Settings',
    this.restrictedTitle = 'Camera restricted',
    this.restrictedMessage = 'A device policy blocks the camera.',
    this.cameraUnavailableTitle = 'Camera unavailable',
    this.cameraUnavailableMessage =
        'Another app may be using the camera. Try again in a moment.',
    this.unsupportedTitle = 'Scanning not supported',
    this.unsupportedMessage = 'This device can’t scan cards.',
    this.timeoutTitle = 'Couldn’t read the card',
    this.timeoutMessage =
        'Hold the card flat inside the frame, in good light and without '
        'glare.',
    this.expiredTitle = 'This card has expired',
    this.expiredMessage = 'Use a card that hasn’t expired.',
    this.scanAnother = 'Scan another card',
    this.notFoundTitle = 'No card found',
    this.notFoundMessage = 'Use a sharp, well-lit photo of the card.',
    this.errorTitle = 'Something went wrong',
    this.errorMessage = 'The scanner stopped unexpectedly.',
    this.tryAgain = 'Try again',
  });

  /// The scanner page's title.
  final String title;

  /// The close button's label.
  final String close;

  /// The torch button's label while the torch is off.
  final String torchOn;

  /// The torch button's label while the torch is on.
  final String torchOff;

  /// The orientation button's label while the guide is horizontal.
  final String portraitCard;

  /// The orientation button's label while the guide is vertical.
  final String landscapeCard;

  /// The hint before anything is read, for a horizontal card.
  final String hint;

  /// The hint before anything is read, for a vertical card.
  final String hintPortrait;

  /// The hint once a number is seen but not yet confirmed.
  final String hintHoldStill;

  /// The hint once the number is confirmed and other fields are pending.
  final String hintNumberRead;

  /// The hint while the system interrupts the camera.
  final String hintInterrupted;

  /// The hint while scanning is paused.
  final String hintPaused;

  /// The hint once the scan completes.
  final String hintCompleted;

  /// What screen readers say while the camera starts.
  final String starting;

  /// What screen readers call the card frame.
  final String cardGuide;

  /// The card number's name.
  final String fieldNumber;

  /// The expiry date's name.
  final String fieldExpiry;

  /// The cardholder name's name.
  final String fieldHolderName;

  /// What screen readers say for a field with nothing read yet.
  final String fieldNotRead;

  /// What screen readers say for a confirmed field.
  final String fieldRead;

  /// Precedes the last four digits for screen readers, as in
  /// "Card number, ending 4242".
  final String numberEnding;

  /// Announced when the number is confirmed.
  final String numberReadAnnouncement;

  /// Announced when the expiry date is confirmed.
  final String expiryReadAnnouncement;

  /// Announced when the cardholder name is confirmed.
  final String holderNameReadAnnouncement;

  /// Announced when the scan completes.
  final String completedAnnouncement;

  /// Title when camera permission hasn't been granted yet.
  final String permissionTitle;

  /// Message when camera permission hasn't been granted yet.
  final String permissionMessage;

  /// Button that asks for camera permission.
  final String permissionAction;

  /// Title when only the Settings app can grant camera access.
  final String permissionDeniedTitle;

  /// Message when only the Settings app can grant camera access.
  final String permissionDeniedMessage;

  /// Button that opens the Settings app.
  final String openSettings;

  /// Title when a device policy blocks the camera.
  final String restrictedTitle;

  /// Message when a device policy blocks the camera.
  final String restrictedMessage;

  /// Title when the camera can't start.
  final String cameraUnavailableTitle;

  /// Message when the camera can't start.
  final String cameraUnavailableMessage;

  /// Title when the device can't scan cards.
  final String unsupportedTitle;

  /// Message when the device can't scan cards.
  final String unsupportedMessage;

  /// Title when the scan timed out.
  final String timeoutTitle;

  /// Message when the scan timed out.
  final String timeoutMessage;

  /// Title when the card has expired.
  final String expiredTitle;

  /// Message when the card has expired.
  final String expiredMessage;

  /// Button that scans another card after an expired one.
  final String scanAnother;

  /// Title when a photo showed no card.
  final String notFoundTitle;

  /// Message when a photo showed no card.
  final String notFoundMessage;

  /// Title for any other failure.
  final String errorTitle;

  /// Message for any other failure.
  final String errorMessage;

  /// Button that tries again after a failure.
  final String tryAgain;

  /// The name of [field].
  String fieldName(CardField field) => switch (field) {
    CardField.number => fieldNumber,
    CardField.expiry => fieldExpiry,
    CardField.holderName => fieldHolderName,
  };

  /// What to announce when [field] is confirmed.
  String fieldReadAnnouncement(CardField field) => switch (field) {
    CardField.number => numberReadAnnouncement,
    CardField.expiry => expiryReadAnnouncement,
    CardField.holderName => holderNameReadAnnouncement,
  };
}
