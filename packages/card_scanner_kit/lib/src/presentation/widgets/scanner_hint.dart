import 'package:material_ui/material_ui.dart';

import '../card_scanner_theme.dart';

/// A short instruction in a pill under the card frame. Screen readers read
/// it again whenever it changes.
class ScannerHint extends StatelessWidget {
  /// Creates the hint.
  const ScannerHint({required this.text, required this.theme, super.key});

  /// The instruction.
  final String text;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.hintBackgroundColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: AnimatedSwitcher(
            duration: animate
                ? const Duration(milliseconds: 200)
                : Duration.zero,
            child: Text(
              text,
              key: ValueKey(text),
              textAlign: TextAlign.center,
              style: theme.hintTextStyle,
            ),
          ),
        ),
      ),
    );
  }
}
