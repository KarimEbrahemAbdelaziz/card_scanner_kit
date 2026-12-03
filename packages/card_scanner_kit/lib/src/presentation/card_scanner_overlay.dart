import 'package:material_ui/material_ui.dart';

import '../application/card_scan_options.dart';
import '../application/card_scan_state.dart';
import '../application/card_scanner_controller.dart';
import 'card_scanner_strings.dart';
import 'card_scanner_theme.dart';
import 'widgets/card_guide.dart';
import 'widgets/failure_content.dart';
import 'widgets/field_chips.dart';
import 'widgets/field_reading.dart';
import 'widgets/scanner_hint.dart';
import 'widgets/scanner_message.dart';

/// The default overlay of a `CardScannerView`: the card frame with animated
/// corners, a hint, a chip per field, a spinner while the camera starts,
/// and an explanation with an action when the scan fails.
///
/// Compose it in a custom `overlayBuilder` to add your own widgets on top:
///
/// ```dart
/// CardScannerView(
///   controller: controller,
///   overlayBuilder: (context, state, cardRect) => Stack(
///     children: [
///       CardScannerOverlay(controller: controller, cardRect: cardRect),
///       Positioned(top: 48, left: 16, child: MyBadge()),
///     ],
///   ),
/// );
/// ```
class CardScannerOverlay extends StatelessWidget {
  /// Creates the overlay for [controller], with the card frame at
  /// [cardRect].
  const CardScannerOverlay({
    required this.controller,
    required this.cardRect,
    this.theme,
    this.strings = const CardScannerStrings(),
    this.showHint = true,
    this.showFields = true,
    super.key,
  });

  /// The scan to show.
  final CardScannerController controller;

  /// The card frame, in the coordinates of the space the overlay fills.
  final Rect cardRect;

  /// Overrides the app theme's `CardScannerTheme`.
  final CardScannerTheme? theme;

  /// The text shown and announced.
  final CardScannerStrings strings;

  /// Whether to show the hint under the card frame.
  final bool showHint;

  /// Whether to show a chip per field under the card frame.
  final bool showFields;

  /// The guide's emphasis for [state]: 0 while searching, 0.5 once a number
  /// is seen, 1 once it is confirmed.
  static double emphasisOf(CardScanState state) => switch (state) {
    CardScanCompleted() => 1,
    CardScanScanning(:final progress) ||
    CardScanPaused(:final progress) when progress.number.isLocked => 1,
    CardScanScanning(:final progress) ||
    CardScanPaused(:final progress) when progress.number.isDetected => 0.5,
    _ => 0,
  };

  /// The hint for [state], or null when there is none.
  static String? hintOf(
    CardScanState state,
    CardScannerStrings strings,
    CardOrientation orientation,
  ) => switch (state) {
    CardScanScanning(interrupted: true) => strings.hintInterrupted,
    CardScanScanning(:final progress) when progress.number.isLocked =>
      strings.hintNumberRead,
    CardScanScanning(:final progress) when progress.number.isDetected =>
      strings.hintHoldStill,
    CardScanScanning() => switch (orientation) {
      CardOrientation.landscape => strings.hint,
      CardOrientation.portrait => strings.hintPortrait,
    },
    CardScanPaused() => strings.hintPaused,
    CardScanCompleted() => strings.hintCompleted,
    _ => null,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller.value;
      final style = ResolvedCardScannerTheme.of(context, theme);
      final cameraOn = state.preview != null;
      final failure = state is CardScanFailed
          ? FailureContent.of(state.error, strings, controller)
          : null;
      final hint = showHint
          ? hintOf(state, strings, controller.options.cardOrientation)
          : null;
      final readings = !showFields
          ? null
          : switch (state) {
              CardScanCompleted(:final card) => FieldReading.fromCard(
                card,
                controller.options.fields,
                strings,
              ),
              CardScanScanning(:final progress) ||
              CardScanPaused(:final progress) => FieldReading.fromProgress(
                progress,
                controller.options.fields,
                strings,
              ),
              _ => null,
            };
      final starting =
          state is CardScanStarting || state is CardScanRequestingPermission;

      return Stack(
        fit: StackFit.expand,
        children: [
          if (failure == null || cameraOn)
            AnimatedCardGuide(
              rect: cardRect,
              emphasis: emphasisOf(state),
              theme: style,
              semanticLabel: strings.cardGuide,
            ),
          if (starting)
            Positioned.fromRect(
              rect: cardRect,
              child: Center(
                child: Semantics(
                  label: strings.starting,
                  child: CircularProgressIndicator(color: style.guideColor),
                ),
              ),
            ),
          if (failure == null && (hint != null || readings != null))
            Positioned(
              left: 16,
              right: 16,
              top: cardRect.bottom + 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hint != null) ScannerHint(text: hint, theme: style),
                  if (hint != null && readings != null)
                    const SizedBox(height: 12),
                  if (readings != null)
                    FieldChips(
                      readings: readings,
                      theme: style,
                      strings: strings,
                    ),
                ],
              ),
            ),
          if (failure != null)
            ScannerMessage(
              icon: failure.icon,
              title: failure.title,
              message: failure.message,
              actionLabel: failure.actionLabel,
              onAction: failure.action,
            ),
        ],
      );
    },
  );
}
