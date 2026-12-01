/// Pure-Dart card text parsing for `card_scanner_plus`.
///
/// Turns recognized text lines (with their positions on the card) into a
/// validated card: number, expiry date, cardholder name and brand. Supports
/// single-row, single-column (four stacked groups) and 2×2 number layouts.
///
/// This package has no Flutter dependency, so it can be tested with
/// `dart test` and reused anywhere Dart runs.
///
/// Implementation lands in milestone 1 — see `docs/ARCHITECTURE.md`.
library;
