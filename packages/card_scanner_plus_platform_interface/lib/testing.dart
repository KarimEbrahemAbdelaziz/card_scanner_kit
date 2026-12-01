/// Test support for `card_scanner_plus`: an in-memory platform that replays
/// recognized text without a camera.
///
/// ```dart
/// import 'package:card_scanner_plus_platform_interface/testing.dart';
///
/// final fake = FakeCardScannerPlatform();
/// CardScannerPlatform.instance = fake;
/// ```
library;

export 'card_scanner_plus_platform_interface.dart';
export 'src/testing/fake_card_scanner_platform.dart';
