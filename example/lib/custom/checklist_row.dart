import 'package:material_ui/material_ui.dart';

/// One field in the custom scanner's checklist: an indicator, its name and
/// what was read.
class ChecklistRow extends StatelessWidget {
  const ChecklistRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.locked,
    this.optional = false,
    super.key,
  });

  final String label;

  /// What was read so far, safe to show, or null.
  final String? value;

  /// How close the field is to being confirmed, from 0 to 1.
  final double fraction;
  final bool locked;

  /// Whether the scan can finish without this field.
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final value = this.value;
    return Semantics(
      label:
          '$label${optional ? ', optional' : ''}: '
          '${value ?? 'not read yet'}${locked ? ', confirmed' : ''}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 28,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: locked
                    ? Icon(
                        Icons.check_circle_rounded,
                        key: const ValueKey('locked'),
                        color: colors.primary,
                        size: 28,
                      )
                    : Padding(
                        key: const ValueKey('progress'),
                        padding: const EdgeInsets.all(3),
                        child: CircularProgressIndicator(
                          value: fraction,
                          strokeWidth: 3,
                          backgroundColor: colors.outlineVariant,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    optional ? '$label · optional' : label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value ?? 'Looking…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: value == null
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
