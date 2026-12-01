# Changelog

## 0.1.0-dev

- **Milestone 1: the parsing engine.**
  - OCR input models (`OcrLine`, `OcrFrame`, `NormalizedRect`) with JSON
    support.
  - Card models: `CardNumber`, `CardExpiry`, `ScannedCard` and `CardBrand`.
  - `CardBrandRegistry` with IIN ranges and lengths for nine networks,
    including the Mada BIN table.
  - `CardNumberExtractor` for row, column and 2×2 grid layouts, with box
    border cleanup, misread repair and distractor filtering.
  - `ExpiryExtractor` and `HolderNameExtractor`.
  - `CardTextParser`, `CardScanAggregator`, `FieldVoter` and
    `RequiredFieldsPolicy`.
  - Synthetic recorded fixtures for every layout.
- **Milestone 0:** package scaffold.
