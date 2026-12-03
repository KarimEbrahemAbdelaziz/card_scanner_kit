import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'brand_palette.dart';
import 'card_chip.dart';

/// A scanned card drawn as a payment card, with the number masked unless
/// [revealed].
class CardFace extends StatelessWidget {
  const CardFace({required this.card, this.revealed = false, super.key});

  final ScannedCard card;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BrandPalette.of(card.brand, theme.colorScheme);
    final number = revealed ? card.number.formatted : card.number.masked;
    final digits = TextStyle(
      color: palette.foreground,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      label:
          '${card.brand.isKnown ? card.brand.displayName : 'Card'} ending '
          '${card.number.last4.split('').join(' ')}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: PreviewGeometry.cardAspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: palette.gradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: palette.colors.last.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CardChip(),
                    const Spacer(),
                    Text(
                      card.brand.isKnown ? card.brand.displayName : 'Card',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: palette.foreground,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        number,
                        key: ValueKey(revealed),
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.headlineSmall
                            ?.merge(digits)
                            .copyWith(letterSpacing: 2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        card.holderName ?? 'NAME NOT READ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.foreground.withValues(
                            alpha: card.holderName == null ? 0.6 : 1,
                          ),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'VALID THRU',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.foreground.withValues(alpha: 0.7),
                            fontSize: 9,
                          ),
                        ),
                        Text(
                          card.expiry?.formatted ?? '--/--',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.titleSmall?.merge(digits),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
