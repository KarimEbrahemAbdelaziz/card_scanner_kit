# Changelog

## 1.0.0 (2026-12-01)

First public release. Pure-Dart card text parsing, with no Flutter dependency.

- OCR input models (`OcrLine`, `OcrFrame`, `NormalizedRect`) with JSON
  support; the JSON is also the recorded-fixture format.
- Card models: `CardNumber` (masked `toString`), `CardExpiry`, `ScannedCard`
  and the open `CardBrand` set.
- `CardBrandRegistry`: IIN ranges and lengths for Visa, Mastercard, Amex,
  Discover, JCB, Diners, UnionPay, Maestro and Mada (97 BINs, higher
  priority on co-badged cards); `extend` and `without` for custom networks.
- `CardNumberExtractor` for single-row, single-column (boxed) and 2×2
  layouts: geometric group linking, box-border cleanup, misread repair,
  phone-number and CVV distractor filtering, strict and lenient validation.
- `ExpiryExtractor` (expiry and start labels, wrapped labels) and
  `HolderNameExtractor` (Latin names, stoplist, distance scoring).
- `CardTextParser` with replaceable extractors.
- `FieldVoter`, `CardScanAggregator`, `ScanProgress` and
  `RequiredFieldsPolicy` for confirming fields across frames.
- Recorded synthetic fixtures for every layout.
