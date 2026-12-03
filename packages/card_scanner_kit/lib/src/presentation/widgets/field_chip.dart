import 'package:card_scanner_kit_core/card_scanner_kit_core.dart';
import 'package:material_ui/material_ui.dart';

import '../card_scanner_strings.dart';
import '../card_scanner_theme.dart';
import 'field_reading.dart';

/// One field's chip: its icon and what was read, highlighted once the
/// field is confirmed.
class FieldChip extends StatelessWidget {
  /// Creates the chip.
  const FieldChip({
    required this.reading,
    required this.theme,
    required this.strings,
    super.key,
  });

  /// What was read.
  final FieldReading reading;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  /// Labels for screen readers.
  final CardScannerStrings strings;

  static IconData _icon(CardField field) => switch (field) {
    CardField.number => Icons.credit_card_rounded,
    CardField.expiry => Icons.event_rounded,
    CardField.holderName => Icons.person_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    final duration = animate
        ? const Duration(milliseconds: 220)
        : Duration.zero;
    final locked = reading.locked;
    final foreground = locked
        ? theme.chipLockedForegroundColor
        : theme.chipForegroundColor;
    final name = strings.fieldName(reading.field);
    final text = reading.text;
    final status = text == null
        ? strings.fieldNotRead
        : [reading.spoken ?? text, if (locked) strings.fieldRead].join(', ');
    // Digits and dates read left to right in every language.
    final ltrValue = reading.field != CardField.holderName && text != null;

    return Semantics(
      label: '$name, $status',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 12, 6),
        decoration: BoxDecoration(
          color: locked ? theme.guideLockedColor : theme.chipBackgroundColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: duration,
              child: Icon(
                locked ? Icons.check_circle_rounded : _icon(reading.field),
                key: ValueKey(locked),
                size: 16,
                color: foreground,
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                text ?? name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: ltrValue ? TextDirection.ltr : null,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: text == null
                      ? foreground.withValues(alpha: 0.7)
                      : foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
