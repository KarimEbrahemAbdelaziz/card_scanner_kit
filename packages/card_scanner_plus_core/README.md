# card_scanner_plus_core

Pure-Dart parsing engine behind `card_scanner_plus`. It turns recognized text
lines and their positions into a card: number, expiry date, cardholder name
and brand.

- **No Flutter dependency.** Tests run with `dart test` in milliseconds.
- **One source of truth.** iOS and Android send raw text. All card logic lives
  here, so both platforms give identical results.

> Status: scaffold only (milestone 0). Parsers land in milestone 1.

## Responsibilities

| Area | What it does |
|---|---|
| Number layouts | Assembles digit groups by position: single row, single column of four rows, 2×2 grid |
| Validation | Luhn check, brand detection by number prefix (BIN), allowed lengths per brand; Mada built in |
| Expiry | `MM/YY`, `MM/YYYY`, `MM-YY`; labels like VALID THRU and EXP. DATE, including labels wrapped over two lines |
| Name | Latin-only heuristics, stoplist, position relative to the number |
| Voting | Locks each field once enough consecutive frames agree |

Apps don't depend on this package directly. They use
[`card_scanner_plus`](../card_scanner_plus), which re-exports the models.

## License

MIT. See [LICENSE](../../LICENSE).
