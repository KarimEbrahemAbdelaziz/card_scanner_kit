import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'application/card_scan_error.dart';
import 'application/card_scan_options.dart';
import 'application/card_scan_outcome.dart';
import 'application/scan_session.dart';
import 'presentation/card_scanner_page.dart';
import 'presentation/card_scanner_strings.dart';
import 'presentation/card_scanner_theme.dart';

/// Scans payment cards with the camera or from photos.
///
/// - [scan] opens a ready-made full-screen scanner.
/// - [scanImage] reads a card from a photo, without UI.
///
/// For the scanner inside your own screen, use a `CardScannerView` with a
/// `CardScannerController`.
abstract final class CardScanner {
  /// Opens the full-screen scanner and returns how the scan ended.
  ///
  /// ```dart
  /// switch (await CardScanner.scan(context)) {
  ///   case CardScanSuccess(:final card):
  ///     print(card.number.masked);
  ///   case CardScanCancelled():
  ///     break;
  ///   case CardScanFailure(:final error):
  ///     print(error);
  /// }
  /// ```
  ///
  /// The scanner covers the whole app unless [useRootNavigator] is false.
  /// See [CardScannerPage] for when each outcome is returned.
  static Future<CardScanOutcome> scan(
    BuildContext context, {
    CardScanOptions options = CardScanOptions.standard,
    CardScannerTheme? theme,
    CardScannerStrings strings = const CardScannerStrings(),
    bool useRootNavigator = true,
  }) async {
    final outcome = await Navigator.of(context, rootNavigator: useRootNavigator)
        .push(
          CardScannerPage.route(
            options: options,
            theme: theme,
            strings: strings,
          ),
        );
    return outcome ?? const CardScanCancelled();
  }

  /// Reads a card from a photo: JPEG, PNG or HEIC [bytes]. Needs no camera
  /// permission.
  ///
  /// Returns [CardScanSuccess], or [CardScanFailure] with:
  ///
  /// - [CardScanNotFound] when the photo shows no card number or misses a
  ///   required field.
  /// - [CardScanInvalidImage] when the bytes aren't an image.
  /// - [CardScanCardExpired] for an expired card, unless
  ///   [CardScanOptions.acceptExpired].
  ///
  /// A single photo can't be cross-checked like camera frames, so prefer
  /// strict validation (the default). [now] (default: the current time)
  /// decides whether the card has expired.
  static Future<CardScanOutcome> scanImage(
    Uint8List bytes, {
    CardScanOptions options = CardScanOptions.standard,
    DateTime? now,
  }) async {
    final RecognizedTextFrame frame;
    try {
      frame = await CardScannerPlatform.instance.recognizeImage(bytes);
    } on CardScannerException catch (exception) {
      return CardScanFailure(CardScanError.fromPlatform(exception));
    }
    final at = now ?? DateTime.now();
    final result = options.parser.parse([
      for (final line in frame.lines) line.toOcrLine(),
    ], now: at);
    final missing = {
      CardField.number,
      ...options.requiredFields,
    }.where((field) => !_found(result, field)).toSet();
    final card = result.toScannedCard();
    if (card == null || missing.isNotEmpty) {
      return CardScanFailure(CardScanNotFound(missing));
    }
    if (!options.acceptExpired && (card.expiry?.isExpired(now: at) ?? false)) {
      return CardScanFailure(CardScanCardExpired(card));
    }
    return CardScanSuccess(card);
  }

  static bool _found(CardParseResult result, CardField field) =>
      switch (field) {
        CardField.number => result.number != null,
        CardField.expiry => result.expiry != null,
        CardField.holderName => result.holderName != null,
      };
}
