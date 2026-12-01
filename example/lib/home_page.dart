import 'package:flutter/material.dart';

import 'live_scan/live_scan_page.dart';

/// The example's home screen. The full showcase arrives in milestone 6.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Card Scanner Plus', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Reads the number, expiry date and cardholder name on your '
                'device. Nothing leaves the phone.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Center(
                child: Container(
                  width: 220,
                  height: 220 / (85.60 / 53.98),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [colors.primary, colors.tertiary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: 0.35),
                        blurRadius: 32,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.document_scanner_rounded,
                    size: 56,
                    color: colors.onPrimary,
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const LiveScanPage(),
                  ),
                ),
                icon: const Icon(Icons.photo_camera_rounded),
                label: const Text('Scan a card'),
              ),
              const SizedBox(height: 12),
              Text(
                'Preview build: live scanning with debug overlays. Works with '
                'row, single-column and 2×2 card numbers.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
