import 'dart:async';

import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'checklist_panel.dart';
import 'custom_top_bar.dart';
import 'progress_frame.dart';

/// The custom scanner's overlay, drawn by the app over `CardScannerView`:
/// a frame that fills as fields are confirmed, a hint and a checklist.
///
/// Failures (permission, camera, timeout) use the library's
/// [CardScannerOverlay], which already explains each one and offers the
/// right action.
class CustomOverlay extends StatelessWidget {
  const CustomOverlay({
    required this.controller,
    required this.state,
    required this.cardRect,
    required this.onUseCard,
    required this.onClose,
    super.key,
  });

  final CardScannerController controller;
  final CardScanState state;
  final Rect cardRect;
  final ValueChanged<ScannedCard> onUseCard;
  final VoidCallback onClose;

  /// How much of the scan is done, from 0 to 1. The number counts for half.
  static double progressOf(CardScanState state, List<CardField> fields) {
    if (state is CardScanCompleted) return 1;
    final progress = state.progress;
    if (progress == null) return 0;
    final others = fields.where((f) => f != CardField.number).toList();
    final number = progress.number.fraction;
    if (others.isEmpty) return number;
    final rest =
        others.map((f) => progress[f].fraction).reduce((a, b) => a + b) /
        others.length;
    return number / 2 + rest / 2;
  }

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final topBar = CustomTopBar(controller: controller, onClose: onClose);
    if (state is CardScanFailed) {
      return Stack(
        fit: StackFit.expand,
        children: [
          CardScannerOverlay(controller: controller, cardRect: cardRect),
          topBar,
        ],
      );
    }

    final theme = Theme.of(context);
    final options = controller.options;
    final fields = options.fields;
    final card = state is CardScanCompleted ? state.card : null;
    final progress = state.progress;
    final entries = [
      for (final field in fields)
        ChecklistEntry(
          label: switch (field) {
            CardField.number => 'Card number',
            CardField.expiry => 'Expiry date',
            CardField.holderName => 'Cardholder name',
          },
          value: switch (field) {
            CardField.number =>
              (card?.number ?? progress?.number.value)?.masked,
            CardField.expiry =>
              (card?.expiry ?? progress?.expiry.value)?.formatted,
            CardField.holderName =>
              card?.holderName ?? progress?.holderName.value,
          },
          fraction: card != null ? 1 : progress?[field].fraction ?? 0,
          locked: switch (field) {
            CardField.number =>
              card != null || progress?.number.isLocked == true,
            CardField.expiry =>
              card?.expiry != null || progress?.expiry.isLocked == true,
            CardField.holderName =>
              card?.holderName != null || progress?.holderName.isLocked == true,
          },
          optional:
              field != CardField.number &&
              !options.requiredFields.contains(field),
        ),
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        ProgressFrame(
          rect: cardRect,
          progress: progressOf(state, fields),
          color: card != null
              ? const Color(0xFF4ADE80)
              : theme.colorScheme.primaryFixedDim,
        ),
        Positioned(
          left: 24,
          right: 24,
          top: cardRect.top - 56,
          child: Text(
            switch (state) {
              CardScanScanning(interrupted: true) => 'Camera paused',
              CardScanCompleted() => 'Got it',
              CardScanScanning(:final progress) when progress.number.isLocked =>
                'Almost there…',
              _ => 'Hold your card inside the frame',
            },
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
          ),
        ),
        topBar,
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ChecklistPanel(
                entries: entries,
                completed: card != null,
                onUseCard: () => onUseCard(card!),
                onScanAgain: () => unawaited(controller.reset()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
