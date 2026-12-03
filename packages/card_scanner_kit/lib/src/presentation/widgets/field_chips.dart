import 'package:material_ui/material_ui.dart';

import '../card_scanner_strings.dart';
import '../card_scanner_theme.dart';
import 'field_chip.dart';
import 'field_reading.dart';

/// A row of chips, one per field, showing what was read and which fields
/// are confirmed.
class FieldChips extends StatelessWidget {
  /// Creates the chips.
  const FieldChips({
    required this.readings,
    required this.theme,
    required this.strings,
    super.key,
  });

  /// One reading per chip, in order.
  final List<FieldReading> readings;

  /// The resolved scanner theme.
  final ResolvedCardScannerTheme theme;

  /// Labels for screen readers.
  final CardScannerStrings strings;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final reading in readings)
        FieldChip(reading: reading, theme: theme, strings: strings),
    ],
  );
}
