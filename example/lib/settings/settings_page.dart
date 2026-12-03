import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../app/example_settings.dart';
import '../app/settings_scope.dart';
import 'choice_setting.dart';
import 'settings_section.dart';

/// The scan options, camera settings and appearance every scanner in the
/// example uses.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final theme = Theme.of(context);
    void update(ExampleSettings Function(ExampleSettings) change) =>
        SettingsScope.update(context, change);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            SettingsSection(
              title: 'Scanning',
              children: [
                SwitchListTile(
                  title: const Text('Require the expiry date'),
                  subtitle: const Text(
                    'Otherwise the scan waits up to 1.5 s for it after the '
                    'number',
                  ),
                  value: settings.requireExpiry,
                  onChanged: (value) =>
                      update((s) => s.copyWith(requireExpiry: value)),
                ),
                SwitchListTile(
                  title: const Text('Require the cardholder name'),
                  value: settings.requireName,
                  onChanged: (value) =>
                      update((s) => s.copyWith(requireName: value)),
                ),
                ChoiceSetting<CardValidation>(
                  title: 'Number check',
                  subtitle: settings.validation == CardValidation.strict
                      ? 'Luhn check and network lengths'
                      : 'No Luhn check; exact grouping and 5 agreeing frames',
                  choices: const [
                    (CardValidation.strict, 'Strict'),
                    (CardValidation.lenient, 'Lenient'),
                  ],
                  selected: settings.validation,
                  onChanged: (value) =>
                      update((s) => s.copyWith(validation: value)),
                ),
                ChoiceSetting<ScanTimeout>(
                  title: 'Time limit',
                  choices: [
                    for (final timeout in ScanTimeout.values)
                      (timeout, timeout.label),
                  ],
                  selected: settings.timeout,
                  onChanged: (value) =>
                      update((s) => s.copyWith(timeout: value)),
                ),
                SwitchListTile(
                  title: const Text('Accept expired cards'),
                  value: settings.acceptExpired,
                  onChanged: (value) =>
                      update((s) => s.copyWith(acceptExpired: value)),
                ),
              ],
            ),
            SettingsSection(
              title: 'Camera',
              children: [
                ChoiceSetting<CardOrientation>(
                  title: 'Card frame',
                  choices: const [
                    (CardOrientation.landscape, 'Horizontal'),
                    (CardOrientation.portrait, 'Vertical'),
                  ],
                  selected: settings.cardOrientation,
                  onChanged: (value) =>
                      update((s) => s.copyWith(cardOrientation: value)),
                ),
                ChoiceSetting<bool>(
                  title: 'Read text in',
                  choices: const [(true, 'Card frame'), (false, 'Whole image')],
                  selected: settings.restrictToGuide,
                  onChanged: (value) =>
                      update((s) => s.copyWith(restrictToGuide: value)),
                ),
                ChoiceSetting<CameraResolution>(
                  title: 'Resolution',
                  choices: const [
                    (CameraResolution.medium, '720p'),
                    (CameraResolution.high, '1080p'),
                    (CameraResolution.veryHigh, '4K'),
                  ],
                  selected: settings.resolution,
                  onChanged: (value) =>
                      update((s) => s.copyWith(resolution: value)),
                ),
                SwitchListTile(
                  title: const Text('Vibrate when a card is read'),
                  value: settings.haptics,
                  onChanged: (value) =>
                      update((s) => s.copyWith(haptics: value)),
                ),
              ],
            ),
            SettingsSection(
              title: 'Appearance',
              children: [
                ChoiceSetting<ThemeMode>(
                  title: 'Theme',
                  choices: const [
                    (ThemeMode.system, 'System'),
                    (ThemeMode.light, 'Light'),
                    (ThemeMode.dark, 'Dark'),
                  ],
                  selected: settings.themeMode,
                  onChanged: (value) =>
                      update((s) => s.copyWith(themeMode: value)),
                ),
                SwitchListTile(
                  title: const Text('Scanner in app colours'),
                  subtitle: const Text(
                    'Styles the library scanner with a CardScannerTheme',
                  ),
                  value: settings.brandedScanner,
                  onChanged: (value) =>
                      update((s) => s.copyWith(brandedScanner: value)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Settings stay in memory and reset when the app restarts. '
                'Card data is never saved.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
