import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter_test/flutter_test.dart';

/// A recognized line with confidence 0.9.
RecognizedTextLine line(
  String text,
  double left,
  double top,
  double width,
  double height,
) => RecognizedTextLine(
  text,
  NormalizedBox(left: left, top: top, width: width, height: height),
  confidence: 0.9,
);

/// A card front as an upright portrait camera image shows it. The number
/// locks after 3 frames, the expiry after 3 and the name after 5.
final cardFront = [
  line('4242 4242 4242 4242', 0.1, 0.35, 0.8, 0.04),
  line('VALID THRU 08/29', 0.4, 0.41, 0.3, 0.015),
  line('JANE DOE', 0.1, 0.45, 0.3, 0.03),
];

/// Only the number line of [cardFront].
final numberOnly = [cardFront.first];

/// A portrait preview, as iOS reports it.
const portraitPreview = ScannerPreview(
  textureId: 7,
  width: 1080,
  height: 1920,
  hasTorch: true,
);

/// Installs a fake platform for the current test and restores the real one
/// afterwards.
FakeCardScannerPlatform installFakePlatform({
  ScannerPreview preview = portraitPreview,
}) {
  final original = CardScannerPlatform.instance;
  final fake = FakeCardScannerPlatform(preview: preview);
  CardScannerPlatform.instance = fake;
  addTearDown(() {
    CardScannerPlatform.instance = original;
    return fake.dispose();
  });
  return fake;
}

/// Lets broadcast stream events and other microtasks run.
Future<void> settle() => Future<void>.delayed(Duration.zero);
