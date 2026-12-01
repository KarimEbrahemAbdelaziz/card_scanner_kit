import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';

/// Which way the card guide is drawn.
enum CardOrientation {
  /// A horizontal card, wider than it is tall. Most cards.
  landscape,

  /// A vertical card, taller than it is wide.
  portrait;

  /// The other orientation.
  CardOrientation get flipped => switch (this) {
    landscape => portrait,
    portrait => landscape,
  };
}

/// How a scan behaves: which fields it needs, how strictly it checks them,
/// when it gives up, and how the camera runs.
///
/// ```dart
/// const options = CardScanOptions(
///   requiredFields: {CardField.number, CardField.expiry},
///   timeout: Duration(seconds: 30),
/// );
/// ```
@immutable
final class CardScanOptions {
  /// Creates options. The defaults suit most apps: [standard].
  const CardScanOptions({
    this.requiredFields = const {CardField.number},
    this.optionalFields = const {CardField.expiry, CardField.holderName},
    this.gracePeriod = const Duration(milliseconds: 1500),
    this.policy,
    this.validation = CardValidation.strict,
    this.brands = CardBrandRegistry.standard,
    this.thresholds = const VotingThresholds(),
    this.timeout,
    this.acceptExpired = true,
    this.cardOrientation = CardOrientation.landscape,
    this.restrictToGuide = true,
    this.haptics = true,
    this.secureScreen = false,
    this.resolution = CameraResolution.high,
    this.recognitionMode = RecognitionMode.accurate,
    this.maxFramesPerSecond = 10,
  }) : assert(
         maxFramesPerSecond > 0 && maxFramesPerSecond <= 30,
         'maxFramesPerSecond must be between 1 and 30',
       );

  /// The defaults: the number is required, the expiry date and name get
  /// [gracePeriod] to lock after it, strict validation, no timeout.
  static const standard = CardScanOptions();

  /// Fields the scan must read before it completes. The number is always
  /// required, even when it isn't listed.
  final Set<CardField> requiredFields;

  /// Fields worth waiting [gracePeriod] for once the [requiredFields] lock.
  final Set<CardField> optionalFields;

  /// How long to wait for [optionalFields] after the [requiredFields] lock.
  final Duration gracePeriod;

  /// A custom completion rule. When set, it replaces [requiredFields],
  /// [optionalFields] and [gracePeriod] for deciding when the scan is
  /// complete. Those fields still pick which fields the default UI shows.
  final ScanPolicy? policy;

  /// How strictly a card number must check out.
  final CardValidation validation;

  /// The card networks, their number prefixes and lengths.
  final CardBrandRegistry brands;

  /// How many agreeing frames lock each field.
  final VotingThresholds thresholds;

  /// How long to scan without completing before failing with
  /// `CardScanTimeout`. Null (the default) scans until cancelled.
  ///
  /// The countdown restarts whenever scanning resumes after a pause, a reset
  /// or a camera interruption.
  final Duration? timeout;

  /// Whether a card whose expiry date has passed completes the scan. When
  /// false, such a scan fails with `CardScanCardExpired`.
  final bool acceptExpired;

  /// Which way the card guide is drawn when scanning starts.
  final CardOrientation cardOrientation;

  /// Whether to recognize text only in and around the card guide. Faster,
  /// and text outside the card can't interfere. When false, the whole
  /// camera image is read.
  final bool restrictToGuide;

  /// Whether the device vibrates briefly when the scan completes.
  final bool haptics;

  /// Whether to block screenshots and screen recording while the camera
  /// runs. Android only; iOS has no equivalent.
  final bool secureScreen;

  /// The camera capture resolution.
  final CameraResolution resolution;

  /// How thoroughly the platform recognizes text.
  final RecognitionMode recognitionMode;

  /// The most frames recognized per second, from 1 to 30.
  final int maxFramesPerSecond;

  /// Every field the scan reads: the number first, then the
  /// [requiredFields] and [optionalFields] in [CardField] order.
  List<CardField> get fields => [
    for (final field in CardField.values)
      if (field == CardField.number ||
          requiredFields.contains(field) ||
          optionalFields.contains(field))
        field,
  ];

  /// The completion rule in effect: [policy], or a [RequiredFieldsPolicy]
  /// built from [requiredFields], [optionalFields] and [gracePeriod].
  ScanPolicy get effectivePolicy =>
      policy ??
      RequiredFieldsPolicy(
        required: {CardField.number, ...requiredFields},
        optional: optionalFields,
        gracePeriod: gracePeriod,
      );

  /// The parser for these options.
  CardTextParser get parser =>
      CardTextParser(brands: brands, validation: validation);

  /// The camera configuration for these options, recognizing text in
  /// [regionOfInterest] (null for the whole image).
  ScannerConfig toScannerConfig({NormalizedBox? regionOfInterest}) =>
      ScannerConfig(
        resolution: resolution,
        regionOfInterest: regionOfInterest,
        maxFramesPerSecond: maxFramesPerSecond,
        recognitionMode: recognitionMode,
        secureScreen: secureScreen,
      );

  /// Whether switching from [other] to these options changes how frames
  /// are parsed or voted on, so the votes so far no longer apply.
  bool changesVotingFrom(CardScanOptions other) =>
      validation != other.validation ||
      brands != other.brands ||
      thresholds != other.thresholds ||
      !setEquals(requiredFields, other.requiredFields) ||
      !setEquals(optionalFields, other.optionalFields) ||
      gracePeriod != other.gracePeriod ||
      policy != other.policy;

  /// A copy with the given fields replaced.
  ///
  /// [policy] and [timeout] can't be cleared this way; build new options
  /// for that.
  CardScanOptions copyWith({
    Set<CardField>? requiredFields,
    Set<CardField>? optionalFields,
    Duration? gracePeriod,
    ScanPolicy? policy,
    CardValidation? validation,
    CardBrandRegistry? brands,
    VotingThresholds? thresholds,
    Duration? timeout,
    bool? acceptExpired,
    CardOrientation? cardOrientation,
    bool? restrictToGuide,
    bool? haptics,
    bool? secureScreen,
    CameraResolution? resolution,
    RecognitionMode? recognitionMode,
    int? maxFramesPerSecond,
  }) => CardScanOptions(
    requiredFields: requiredFields ?? this.requiredFields,
    optionalFields: optionalFields ?? this.optionalFields,
    gracePeriod: gracePeriod ?? this.gracePeriod,
    policy: policy ?? this.policy,
    validation: validation ?? this.validation,
    brands: brands ?? this.brands,
    thresholds: thresholds ?? this.thresholds,
    timeout: timeout ?? this.timeout,
    acceptExpired: acceptExpired ?? this.acceptExpired,
    cardOrientation: cardOrientation ?? this.cardOrientation,
    restrictToGuide: restrictToGuide ?? this.restrictToGuide,
    haptics: haptics ?? this.haptics,
    secureScreen: secureScreen ?? this.secureScreen,
    resolution: resolution ?? this.resolution,
    recognitionMode: recognitionMode ?? this.recognitionMode,
    maxFramesPerSecond: maxFramesPerSecond ?? this.maxFramesPerSecond,
  );

  @override
  bool operator ==(Object other) =>
      other is CardScanOptions &&
      !other.changesVotingFrom(this) &&
      other.timeout == timeout &&
      other.acceptExpired == acceptExpired &&
      other.cardOrientation == cardOrientation &&
      other.restrictToGuide == restrictToGuide &&
      other.haptics == haptics &&
      other.secureScreen == secureScreen &&
      other.resolution == resolution &&
      other.recognitionMode == recognitionMode &&
      other.maxFramesPerSecond == maxFramesPerSecond;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(requiredFields),
    Object.hashAllUnordered(optionalFields),
    gracePeriod,
    policy,
    validation,
    timeout,
    acceptExpired,
    cardOrientation,
    restrictToGuide,
    haptics,
    secureScreen,
    resolution,
    recognitionMode,
    maxFramesPerSecond,
  );

  @override
  String toString() =>
      'CardScanOptions(required: ${requiredFields.map((f) => f.name)}, '
      'optional: ${optionalFields.map((f) => f.name)}, '
      '${validation.name}, timeout: $timeout, '
      'orientation: ${cardOrientation.name})';
}
