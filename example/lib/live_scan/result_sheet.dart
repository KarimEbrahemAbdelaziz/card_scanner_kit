import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:flutter/material.dart';

/// The scanned card, masked by default, with confidence per field.
class ResultSheet extends StatefulWidget {
  const ResultSheet({required this.card, super.key});

  final ScannedCard card;

  @override
  State<ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<ResultSheet> {
  bool _reveal = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = widget.card;
    String percent(double? value) =>
        value == null ? '—' : '${(value * 100).round()}%';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Card scanned', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 85.60 / 53.98,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF312E81),
                      Color(0xFF4F46E5),
                      Color(0xFF0EA5E9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: DefaultTextStyle(
                    style: const TextStyle(color: Colors.white),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              card.brand.isKnown
                                  ? card.brand.displayName
                                  : 'Card',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              card.layout.name,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _reveal
                                ? card.number.formatted
                                : card.number.masked,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              letterSpacing: 2,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                card.holderName ?? 'Name not read',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(card.expiry?.formatted ?? '--/--'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('Number ${percent(card.numberConfidence)}')),
                Chip(label: Text('Expiry ${percent(card.expiryConfidence)}')),
                Chip(label: Text('Name ${percent(card.holderNameConfidence)}')),
                Chip(
                  label: Text(
                    card.number.isLuhnValid ? 'Luhn valid' : 'Luhn invalid',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show full number'),
              value: _reveal,
              onChanged: (value) => setState(() => _reveal = value),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.document_scanner_rounded),
              label: const Text('Scan again'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
