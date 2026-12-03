import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'card_face.dart';
import 'confidence_row.dart';
import 'labels.dart';

/// What the user chose on the [ResultPage].
enum ResultAction { scanAgain, done }

/// A scanned card: drawn as a card with the number masked until revealed,
/// its details and how confident the scanner is in each field.
///
/// Pops with a [ResultAction]. The card is never stored; leaving the page
/// discards it.
class ResultPage extends StatefulWidget {
  const ResultPage({required this.card, this.source = 'Camera', super.key});

  final ScannedCard card;

  /// Where the card came from, for example "Camera" or "Photo".
  final String source;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  bool _revealed = false;

  void _toggle() => setState(() => _revealed = !_revealed);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final card = widget.card;
    final expired = card.expiry?.isExpired() ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Card scanned'),
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(ResultAction.done),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            GestureDetector(
              onTap: _toggle,
              child: CardFace(card: card, revealed: _revealed),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: const Text('Show full number'),
              subtitle: const Text('Only on this screen; nothing is saved'),
              value: _revealed,
              onChanged: (_) => _toggle(),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_balance_rounded),
                    title: const Text('Network'),
                    trailing: Text(
                      card.brand.isKnown ? card.brand.displayName : 'Unknown',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.view_agenda_rounded),
                    title: const Text('Number layout'),
                    trailing: Text(
                      card.layout.label,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.event_rounded),
                    title: const Text('Expiry date'),
                    subtitle: expired
                        ? Text('Expired', style: TextStyle(color: colors.error))
                        : null,
                    trailing: Text(
                      card.expiry?.formatted ?? 'Not read',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_rounded),
                    title: const Text('Cardholder'),
                    trailing: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        card.holderName ?? 'Not read',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      card.number.isLuhnValid
                          ? Icons.verified_rounded
                          : Icons.report_rounded,
                    ),
                    title: const Text('Luhn check'),
                    trailing: Text(
                      card.number.isLuhnValid ? 'Passed' : 'Failed',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.input_rounded),
                    title: const Text('Source'),
                    trailing: Text(
                      widget.source,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Confidence', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ConfidenceRow(
                      label: 'Number',
                      value: card.numberConfidence,
                    ),
                    ConfidenceRow(
                      label: 'Expiry',
                      value: card.expiryConfidence,
                    ),
                    ConfidenceRow(
                      label: 'Name',
                      value: card.holderNameConfidence,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(ResultAction.scanAgain),
              icon: const Icon(Icons.document_scanner_rounded),
              label: const Text('Scan another card'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(ResultAction.done),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
