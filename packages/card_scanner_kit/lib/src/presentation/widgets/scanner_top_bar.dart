import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../application/card_scan_error.dart';
import '../../application/card_scan_options.dart';
import '../../application/card_scanner_controller.dart';
import '../card_scanner_strings.dart';
import '../card_scanner_theme.dart';
import 'round_icon_button.dart';

/// The scanner page's top bar: close, title, card orientation and torch.
class ScannerTopBar extends StatelessWidget {
  /// Creates the bar.
  const ScannerTopBar({
    required this.controller,
    required this.theme,
    required this.strings,
    required this.onClose,
    super.key,
  });

  /// The scan the buttons act on.
  final CardScannerController controller;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  /// Labels and tooltips.
  final CardScannerStrings strings;

  /// Runs when the close button is pressed.
  final VoidCallback onClose;

  Future<void> _toggleTorch() async {
    try {
      await controller.toggleTorch();
    } on CardScanError {
      // The button only shows for cameras with a torch; nothing to add.
    }
  }

  void _flipOrientation() {
    final options = controller.options;
    controller.options = options.copyWith(
      cardOrientation: options.cardOrientation.flipped,
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: theme.controlForegroundColor,
      fontWeight: FontWeight.w600,
    );
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final portrait =
                  controller.options.cardOrientation ==
                  CardOrientation.portrait;
              final scanning = controller.isCameraRunning;
              return Row(
                children: [
                  RoundIconButton(
                    icon: Icons.close_rounded,
                    tooltip: strings.close,
                    theme: theme,
                    onPressed: onClose,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        strings.title,
                        textAlign: TextAlign.center,
                        style: titleStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  RoundIconButton(
                    icon: portrait
                        ? Icons.crop_landscape_rounded
                        : Icons.crop_portrait_rounded,
                    tooltip: portrait
                        ? strings.landscapeCard
                        : strings.portraitCard,
                    theme: theme,
                    onPressed: scanning ? _flipOrientation : null,
                  ),
                  const SizedBox(width: 8),
                  if (controller.hasTorch)
                    RoundIconButton(
                      icon: controller.isTorchOn
                          ? Icons.flashlight_on_rounded
                          : Icons.flashlight_off_rounded,
                      tooltip: controller.isTorchOn
                          ? strings.torchOff
                          : strings.torchOn,
                      theme: theme,
                      selected: controller.isTorchOn,
                      onPressed: () => unawaited(_toggleTorch()),
                    )
                  else
                    // Keeps the title centred.
                    const SizedBox.square(dimension: 48),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
