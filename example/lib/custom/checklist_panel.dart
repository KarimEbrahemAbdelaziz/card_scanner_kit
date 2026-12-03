import 'package:material_ui/material_ui.dart';

import 'checklist_row.dart';

/// One row of the [ChecklistPanel].
@immutable
final class ChecklistEntry {
  const ChecklistEntry({
    required this.label,
    required this.value,
    required this.fraction,
    required this.locked,
    required this.optional,
  });

  final String label;
  final String? value;
  final double fraction;
  final bool locked;
  final bool optional;
}

/// The custom scanner's bottom panel: a checklist of fields and, once the
/// card is read, what to do with it.
class ChecklistPanel extends StatelessWidget {
  const ChecklistPanel({
    required this.entries,
    required this.completed,
    required this.onUseCard,
    required this.onScanAgain,
    super.key,
  });

  final List<ChecklistEntry> entries;
  final bool completed;
  final VoidCallback onUseCard;
  final VoidCallback onScanAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              completed ? 'Card read' : 'Reading your card',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            for (final entry in entries)
              ChecklistRow(
                label: entry.label,
                value: entry.value,
                fraction: entry.fraction,
                locked: entry.locked,
                optional: entry.optional,
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: completed
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onScanAgain,
                              child: const Text('Scan again'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: onUseCard,
                              child: const Text('Use this card'),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
