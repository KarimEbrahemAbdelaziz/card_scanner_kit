import 'dart:async';

import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

/// The custom scanner's top bar: back, title and torch.
class CustomTopBar extends StatelessWidget {
  const CustomTopBar({
    required this.controller,
    required this.onClose,
    super.key,
  });

  final CardScannerController controller;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonStyle = IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.16),
      foregroundColor: Colors.white,
    );
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back',
                style: buttonStyle,
                onPressed: onClose,
                icon: const BackButtonIcon(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Custom scanner',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (controller.hasTorch)
                IconButton(
                  tooltip: controller.isTorchOn
                      ? 'Turn torch off'
                      : 'Turn torch on',
                  style: buttonStyle,
                  isSelected: controller.isTorchOn,
                  onPressed: () => unawaited(
                    controller.toggleTorch().catchError((Object _) {}),
                  ),
                  icon: const Icon(Icons.flashlight_off_rounded),
                  selectedIcon: const Icon(Icons.flashlight_on_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
