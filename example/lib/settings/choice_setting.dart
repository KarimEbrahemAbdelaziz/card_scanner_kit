import 'package:material_ui/material_ui.dart';

/// A setting with a few exclusive choices, shown as a segmented button.
class ChoiceSetting<T> extends StatelessWidget {
  const ChoiceSetting({
    required this.title,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Each choice's value and label, in order.
  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = this.subtitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.bodyLarge),
          if (subtitle != null)
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<T>(
              showSelectedIcon: false,
              segments: [
                for (final (value, label) in choices)
                  ButtonSegment(value: value, label: Text(label)),
              ],
              selected: {selected},
              onSelectionChanged: (values) => onChanged(values.single),
            ),
          ),
        ],
      ),
    );
  }
}
