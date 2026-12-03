import 'package:material_ui/material_ui.dart';

/// One field's confidence as a labelled bar, or "not read".
class ConfidenceRow extends StatelessWidget {
  const ConfidenceRow({required this.label, required this.value, super.key});

  final String label;

  /// From 0 to 1, or null when the field wasn't read.
  final double? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = this.value;
    final percent = value == null ? 'not read' : '${(value * 100).round()}%';
    return Semantics(
      label: '$label confidence: $percent',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value ?? 0,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
            ),
            SizedBox(
              width: 72,
              child: Text(
                percent,
                textAlign: TextAlign.end,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: value == null
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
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
