# card_scanner_plus_core

Pure-Dart parsing engine behind `card_scanner_plus`. It turns recognized text
lines and their positions into a card: number, expiry date, cardholder name
and brand.

- **No Flutter dependency.** Tests run with `dart test` in under a second, and
  parsing one frame takes well under a millisecond.
- **One source of truth.** iOS and Android send raw text. All card logic lives
  here, so both platforms give identical results.

Apps don't depend on this package directly. They use
[`card_scanner_plus`](../card_scanner_plus), which re-exports these types.

## Usage

```dart
import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';

const parser = CardTextParser();

// One frame, for example a photo.
final result = parser.parse(lines);
print(result.number?.value.masked);  // •••• •••• •••• 4242
print(result.number?.layout);        // CardNumberLayout.column
print(result.expiry?.value);         // 08/29
print(result.holderName?.value);     // JANE DOE

// Live camera frames: lock each field once several frames agree.
final aggregator = CardScanAggregator();
const policy = RequiredFieldsPolicy();
for (final frame in frames) {
  final progress = aggregator.add(parser.parse(frame.lines), at: frame.timestamp);
  if (policy.isComplete(progress, frame.timestamp)) {
    return progress.toScannedCard();
  }
}
```

`lines` are `OcrLine`s: text plus a box normalized to 0–1 in the upright
image.

## What it handles

| Area | What it does |
|---|---|
| Number layouts | A single row (spaced, unspaced, or one line per group), a single column of stacked groups, and a 2×2 grid |
| Box borders | Borders read as `\|`, `[ ]`, `( )` or `1` become alternative readings. The grouping, the Luhn check and the frame voting pick the right one |
| Misreads | `O`→`0`, `I`/`l`→`1`, `S`→`5`, `B`→`8`, `Z`→`2` and a few more, only inside digit groups |
| Validation | Strict (Luhn plus the network's lengths), or lenient (exact grouping and more agreeing frames) |
| Brands | Visa, Mastercard (2-series included), Amex, Discover, JCB, Diners Club, UnionPay, Maestro and Mada (97 BINs, which win on co-badged cards) |
| Distractors | Phone number lines, security codes next to CVV/CVC labels, small printed codes, and a trailing group when a 16-digit reading is valid |
| Expiry | `MM/YY`, `MM/YYYY`, `MM-YY`. Labels such as VALID THRU and EXP. DATE, including labels wrapped over two lines. VALID FROM and MEMBER SINCE dates are ignored |
| Name | 2–5 Latin words, at most 26 characters. A stoplist of networks, tiers, banks and labels. Scored by size and distance from the number |
| Voting | The number locks after 3 agreeing frames (5 in lenient mode), the expiry after 3, the name after 5. A policy waits a grace period for optional fields |

## Extending

- **Networks:** `CardBrandRegistry.standard.extend([...])` adds BINs or
  networks, and `without(brand)` removes one.
- **Extractors:** pass your own `FieldExtractor` for the number, expiry or
  name to `CardTextParser`.
- **Geometry:** tune `LayoutTolerances` and `CardGroupings` on
  `CardNumberExtractor`.
- **Completion:** implement `ScanPolicy`, or configure
  `RequiredFieldsPolicy` and `VotingThresholds`.

## Privacy

`CardNumber`, `ScannedCard` and `OcrLine` mask digits and names in
`toString()`, so logging them is safe. Test fixtures are synthetic. See
[test/fixtures/README.md](test/fixtures/README.md).

## License

MIT. See [LICENSE](../../LICENSE).
