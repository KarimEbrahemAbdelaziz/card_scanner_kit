import 'package:flutter/material.dart';

/// Temporary home screen until the full showcase lands in milestone 6.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.credit_card_rounded, size: 72),
                const SizedBox(height: 16),
                Text('Card Scanner Plus', style: textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'Example app scaffold. Scanning arrives in a later milestone.',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
