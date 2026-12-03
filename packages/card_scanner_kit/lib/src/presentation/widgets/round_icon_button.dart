import 'package:material_ui/material_ui.dart';

import '../card_scanner_theme.dart';

/// A round, translucent icon button for use over the camera image.
class RoundIconButton extends StatelessWidget {
  /// Creates the button. It's disabled while [onPressed] is null.
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.theme,
    required this.onPressed,
    this.selected = false,
    super.key,
  });

  /// The icon.
  final IconData icon;

  /// The tooltip, which is also what screen readers say.
  final String tooltip;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  /// Runs when pressed.
  final VoidCallback? onPressed;

  /// Whether the button shows an "on" state, like a lit torch.
  final bool selected;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: tooltip,
    isSelected: selected,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      fixedSize: const Size.square(48),
      backgroundColor: selected
          ? theme.controlForegroundColor
          : theme.controlBackgroundColor,
      foregroundColor: selected
          ? theme.controlBackgroundColor.withValues(alpha: 1)
          : theme.controlForegroundColor,
      disabledBackgroundColor: theme.controlBackgroundColor,
      disabledForegroundColor: theme.controlForegroundColor.withValues(
        alpha: 0.38,
      ),
    ),
  );
}
