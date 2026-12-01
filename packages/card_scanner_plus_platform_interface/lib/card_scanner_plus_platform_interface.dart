/// Platform contract for `card_scanner_plus`.
///
/// Defines what a native implementation must provide: camera permission,
/// a preview texture, torch control, a stream of recognized text frames
/// (text + position + confidence) and still-image recognition.
///
/// Native code never parses card data. It only reports text; parsing lives in
/// `card_scanner_plus_core`.
///
/// The interface and Pigeon messages land in milestone 2 — see
/// `docs/ARCHITECTURE.md`.
library;
