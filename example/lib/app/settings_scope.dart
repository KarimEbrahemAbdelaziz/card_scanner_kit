import 'package:flutter/widgets.dart';

import 'example_settings.dart';

/// Gives the widget tree the example's settings, and rebuilds dependents when
/// they change.
class SettingsScope extends InheritedNotifier<ValueNotifier<ExampleSettings>> {
  const SettingsScope({
    required ValueNotifier<ExampleSettings> settings,
    required super.child,
    super.key,
  }) : super(notifier: settings);

  /// The current settings; rebuilds [context] when they change.
  static ExampleSettings of(BuildContext context) => _notifier(context).value;

  /// The current settings, without rebuilding [context] when they change.
  /// For event handlers.
  static ExampleSettings read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SettingsScope>()!.notifier!.value;

  /// Replaces the settings.
  static void update(
    BuildContext context,
    ExampleSettings Function(ExampleSettings settings) change,
  ) {
    final notifier = context
        .getInheritedWidgetOfExactType<SettingsScope>()!
        .notifier!;
    notifier.value = change(notifier.value);
  }

  static ValueNotifier<ExampleSettings> _notifier(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}
