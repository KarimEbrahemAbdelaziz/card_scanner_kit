import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:flutter/material.dart';

import 'field_tile.dart';

/// Debug switches for the live scan page. Every overlay is off by default,
/// so scanning shows only the camera and the card guide.
final class ScanOptions {
  const ScanOptions({
    this.showFields = false,
    this.showLines = false,
    this.showText = false,
    this.revealDigits = false,
    this.fullFrame = false,
    this.portraitCard = false,
    this.validation = CardValidation.strict,
  });

  /// Highlight what the parser picked in the latest frame: the number
  /// groups, the expiry and the name.
  final bool showFields;

  /// Outline every recognized line.
  final bool showLines;

  /// Print the recognized text above each line.
  final bool showText;

  /// Show the number unmasked while scanning.
  final bool revealDigits;

  /// Recognize text in the whole image instead of the card guide.
  final bool fullFrame;

  /// Use a portrait card guide.
  final bool portraitCard;

  final CardValidation validation;

  ScanOptions copyWith({
    bool? showFields,
    bool? showLines,
    bool? showText,
    bool? revealDigits,
    bool? fullFrame,
    bool? portraitCard,
    CardValidation? validation,
  }) => ScanOptions(
    showFields: showFields ?? this.showFields,
    showLines: showLines ?? this.showLines,
    showText: showText ?? this.showText,
    revealDigits: revealDigits ?? this.revealDigits,
    fullFrame: fullFrame ?? this.fullFrame,
    portraitCard: portraitCard ?? this.portraitCard,
    validation: validation ?? this.validation,
  );
}

/// The bottom panel: live field values, diagnostics and debug switches.
class ScanPanel extends StatelessWidget {
  const ScanPanel({
    required this.progress,
    required this.options,
    required this.onOptionsChanged,
    required this.onReset,
    this.framesPerSecond,
    this.recognitionTime,
    this.lineCount,
    super.key,
  });

  final ScanProgress? progress;
  final ScanOptions options;
  final ValueChanged<ScanOptions> onOptionsChanged;
  final VoidCallback onReset;
  final double? framesPerSecond;
  final Duration? recognitionTime;
  final int? lineCount;

  static const numberColor = Color(0xFF22D3EE);
  static const expiryColor = Color(0xFFFBBF24);
  static const nameColor = Color(0xFFA78BFA);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = this.progress;
    final number = progress?.number;
    final digits = number?.value;
    final layout = progress?.layout;

    final stats = [
      if (framesPerSecond != null) '${framesPerSecond!.toStringAsFixed(1)} fps',
      if (recognitionTime != null) '${recognitionTime!.inMilliseconds} ms',
      if (lineCount != null) '$lineCount lines',
      options.validation.name,
    ].join(' · ');

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldTile(
                icon: Icons.credit_card_rounded,
                label: [
                  'Number',
                  if (digits != null && digits.brand.isKnown)
                    digits.brand.displayName,
                  if (layout != null) layout.name,
                ].join(' · '),
                value: digits == null
                    ? null
                    : options.revealDigits
                    ? digits.formatted
                    : digits.masked,
                fraction: number?.fraction ?? 0,
                locked: number?.isLocked ?? false,
                color: numberColor,
              ),
              FieldTile(
                icon: Icons.event_rounded,
                label: 'Expiry',
                value: progress?.expiry.value?.formatted,
                fraction: progress?.expiry.fraction ?? 0,
                locked: progress?.expiry.isLocked ?? false,
                color: expiryColor,
              ),
              FieldTile(
                icon: Icons.person_rounded,
                label: 'Cardholder',
                value: progress?.holderName.value,
                fraction: progress?.holderName.fraction ?? 0,
                locked: progress?.holderName.isLocked ?? false,
                color: nameColor,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      stats,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onReset,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Reset'),
                  ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Fields'),
                      selected: options.showFields,
                      onSelected: (value) =>
                          onOptionsChanged(options.copyWith(showFields: value)),
                    ),
                    FilterChip(
                      label: const Text('Lines'),
                      selected: options.showLines,
                      onSelected: (value) =>
                          onOptionsChanged(options.copyWith(showLines: value)),
                    ),
                    FilterChip(
                      label: const Text('Text'),
                      selected: options.showText,
                      onSelected: (value) => onOptionsChanged(
                        options.copyWith(showText: value, showLines: true),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Digits'),
                      selected: options.revealDigits,
                      onSelected: (value) => onOptionsChanged(
                        options.copyWith(revealDigits: value),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Portrait card'),
                      selected: options.portraitCard,
                      onSelected: (value) => onOptionsChanged(
                        options.copyWith(portraitCard: value),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Full frame'),
                      selected: options.fullFrame,
                      onSelected: (value) =>
                          onOptionsChanged(options.copyWith(fullFrame: value)),
                    ),
                    FilterChip(
                      label: const Text('Lenient'),
                      selected: options.validation == CardValidation.lenient,
                      onSelected: (value) => onOptionsChanged(
                        options.copyWith(
                          validation: value
                              ? CardValidation.lenient
                              : CardValidation.strict,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
