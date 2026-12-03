import 'dart:async';

import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings_scope.dart';
import '../custom/custom_scanner_page.dart';
import '../debug/debug_scanner_page.dart';
import '../photo/photo_scan_page.dart';
import '../result/labels.dart';
import '../result/result_page.dart';
import '../settings/settings_page.dart';
import 'hero_card.dart';
import 'home_action.dart';

/// The example's home screen: the library's ready-made scanner, and the
/// other ways to use it.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// Integration level 1: `CardScanner.scan` with the current settings.
  Future<void> _scan(BuildContext context) async {
    final settings = SettingsScope.read(context);
    final outcome = await CardScanner.scan(
      context,
      options: settings.toScanOptions(),
      theme: settings.scannerTheme(Theme.of(context).colorScheme),
    );
    if (!context.mounted) return;
    switch (outcome) {
      case CardScanSuccess(:final card):
        final action = await Navigator.of(context).push(
          MaterialPageRoute<ResultAction>(
            builder: (context) => ResultPage(card: card),
          ),
        );
        if (action == ResultAction.scanAgain && context.mounted) {
          await _scan(context);
        }
      case CardScanCancelled():
        break;
      case CardScanFailure(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.label)));
    }
  }

  void _open(BuildContext context, Widget page) => unawaited(
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => page)),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Card Scanner Kit',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => _open(context, const SettingsPage()),
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Reads card numbers, expiry dates and names, on your device.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            const HeroCard(),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => unawaited(_scan(context)),
              icon: const Icon(Icons.document_scanner_rounded),
              label: const Text('Scan a card'),
            ),
            const SizedBox(height: 8),
            Text(
              'The library’s ready-made scanner, with your settings.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, bottom: 8),
              child: Semantics(
                header: true,
                child: Text(
                  'More ways to scan',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  HomeAction(
                    icon: Icons.photo_library_rounded,
                    title: 'Scan a photo',
                    subtitle: 'From your photos, the camera or sample cards',
                    onTap: () => _open(context, const PhotoScanPage()),
                  ),
                  HomeAction(
                    icon: Icons.dashboard_customize_rounded,
                    title: 'Custom scanner',
                    subtitle: 'Your own overlay on CardScannerView',
                    onTap: () => _open(context, const CustomScannerPage()),
                  ),
                  HomeAction(
                    icon: Icons.bug_report_rounded,
                    title: 'Debug scanner',
                    subtitle: 'Text boxes, group links, votes and timings',
                    onTap: () => _open(context, const DebugScannerPage()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_rounded,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Runs on this device. Card data is never saved or sent.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
