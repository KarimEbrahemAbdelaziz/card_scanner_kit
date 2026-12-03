import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../result/labels.dart';
import 'debug_overlay_painter.dart';
import 'field_tile.dart';

/// The bottom panel: live field values, diagnostics and debug switches.
class ScanPanel extends StatelessWidget {
  const ScanPanel({
    required this.progress,
    required this.scanOptions,
    required this.onScanOptionsChanged,
    required this.debug,
    required this.onDebugChanged,
    required this.onReset,
    this.framesPerSecond,
    this.recognitionTime,
    this.lineCount,
    super.key,
  });

  final ScanProgress? progress;

  /// The controller's options: card orientation, region and validation.
  final CardScanOptions scanOptions;
  final ValueChanged<CardScanOptions> onScanOptionsChanged;
  final DebugOptions debug;
  final ValueChanged<DebugOptions> onDebugChanged;
  final VoidCallback onReset;
  final double? framesPerSecond;
  final Duration? recognitionTime;
  final int? lineCount;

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
      scanOptions.validation.name,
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
                  if (layout != null) layout.label,
                ].join(' · '),
                value: digits == null
                    ? null
                    : debug.revealDigits
                    ? digits.formatted
                    : digits.masked,
                fraction: number?.fraction ?? 0,
                locked: number?.isLocked ?? false,
                color: DebugOverlayPainter.numberColor,
                votes: number == null
                    ? null
                    : '${number.votes}/${number.threshold}',
              ),
              FieldTile(
                icon: Icons.event_rounded,
                label: 'Expiry',
                value: progress?.expiry.value?.formatted,
                fraction: progress?.expiry.fraction ?? 0,
                locked: progress?.expiry.isLocked ?? false,
                color: DebugOverlayPainter.expiryColor,
                votes: progress == null
                    ? null
                    : '${progress.expiry.votes}/${progress.expiry.threshold}',
              ),
              FieldTile(
                icon: Icons.person_rounded,
                label: 'Cardholder',
                value: progress?.holderName.value,
                fraction: progress?.holderName.fraction ?? 0,
                locked: progress?.holderName.isLocked ?? false,
                color: DebugOverlayPainter.nameColor,
                votes: progress == null
                    ? null
                    : '${progress.holderName.votes}/'
                          '${progress.holderName.threshold}',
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
                      selected: debug.showFields,
                      onSelected: (value) =>
                          onDebugChanged(debug.copyWith(showFields: value)),
                    ),
                    FilterChip(
                      label: const Text('Lines'),
                      selected: debug.showLines,
                      onSelected: (value) =>
                          onDebugChanged(debug.copyWith(showLines: value)),
                    ),
                    FilterChip(
                      label: const Text('Text'),
                      selected: debug.showText,
                      onSelected: (value) => onDebugChanged(
                        debug.copyWith(showText: value, showLines: true),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Digits'),
                      selected: debug.revealDigits,
                      onSelected: (value) =>
                          onDebugChanged(debug.copyWith(revealDigits: value)),
                    ),
                    FilterChip(
                      label: const Text('Portrait card'),
                      selected:
                          scanOptions.cardOrientation ==
                          CardOrientation.portrait,
                      onSelected: (value) => onScanOptionsChanged(
                        scanOptions.copyWith(
                          cardOrientation: value
                              ? CardOrientation.portrait
                              : CardOrientation.landscape,
                        ),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Full frame'),
                      selected: !scanOptions.restrictToGuide,
                      onSelected: (value) => onScanOptionsChanged(
                        scanOptions.copyWith(restrictToGuide: !value),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Lenient'),
                      selected:
                          scanOptions.validation == CardValidation.lenient,
                      onSelected: (value) => onScanOptionsChanged(
                        scanOptions.copyWith(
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
