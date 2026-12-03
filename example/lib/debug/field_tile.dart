import 'package:material_ui/material_ui.dart';

/// One field's live state: what was read so far and how close it is to
/// locking.
class FieldTile extends StatelessWidget {
  const FieldTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.fraction,
    required this.locked,
    required this.color,
    this.votes,
    super.key,
  });

  final IconData icon;
  final String label;
  final String? value;

  /// Vote progress from 0 to 1.
  final double fraction;
  final bool locked;
  final Color color;

  /// Agreeing reads over the reads needed, for example `2/3`.
  final String? votes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label:
          '$label: ${value ?? 'not read yet'}'
          '${locked
              ? ', locked'
              : votes == null
              ? ''
              : ', $votes votes'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    value ?? '—',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 3,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.15),
                    ),
                  ),
                ],
              ),
            ),
            if (votes != null && !locked) ...[
              const SizedBox(width: 12),
              Text(
                votes!,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
            const SizedBox(width: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: locked
                  ? Icon(
                      Icons.lock_rounded,
                      key: const ValueKey('locked'),
                      size: 18,
                      color: color,
                    )
                  : Icon(
                      Icons.lock_open_rounded,
                      key: const ValueKey('open'),
                      size: 18,
                      color: theme.colorScheme.outline,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
