import 'package:card_scanner_plus_example/photo/photo_picker.dart';
import 'package:card_scanner_plus_example/photo/photo_scan_page.dart';
import 'package:card_scanner_plus_example/photo/sample_card.dart';
import 'package:card_scanner_plus_example/result/result_page.dart';
import 'package:card_scanner_plus_platform_interface/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_support.dart';

/// A 1×1 transparent PNG; the fake platform never decodes it.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

final class _FakePicker implements PhotoPicker {
  final List<PhotoSource> requests = [];
  Uint8List? photo;
  PlatformException? error;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    requests.add(source);
    if (error case final error?) throw error;
    return photo;
  }
}

void main() {
  late FakeCardScannerPlatform fake;
  late _FakePicker picker;
  final rendered = <SampleCard>[];

  setUp(() {
    fake = installFakePlatform();
    picker = _FakePicker();
    rendered.clear();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    usePhoneScreen(tester);
    await tester.pumpWidget(
      withSettings(
        PhotoScanPage(
          picker: picker,
          renderSample: (card) async {
            rendered.add(card);
            return _png;
          },
        ),
      ),
    );
  }

  testWidgets('scans a sample card and shows the result', (tester) async {
    fake.imageResult = RecognizedTextFrame(lines: cardFront);
    await pumpPage(tester);
    expect(find.text('Classic'), findsOneWidget);
    expect(find.text('Mada back'), findsOneWidget);

    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(rendered.single.title, 'Classic');
    expect(fake.lastImage, _png);
    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.text('Sample card'), findsOneWidget, reason: 'the source');
  });

  testWidgets('scans a photo from the gallery', (tester) async {
    fake.imageResult = RecognizedTextFrame(lines: cardFront);
    picker.photo = _png;
    await pumpPage(tester);
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    expect(picker.requests, [PhotoSource.gallery]);
    expect(find.byType(ResultPage), findsOneWidget);
  });

  testWidgets('explains a photo without a card', (tester) async {
    picker.photo = _png;
    await pumpPage(tester);
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(picker.requests, [PhotoSource.camera]);
    expect(find.byType(ResultPage), findsNothing);
    expect(
      find.text('No card number was found in this photo.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('The photo being read'), findsOneWidget);
  });

  testWidgets('does nothing when the picker is cancelled', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    expect(fake.calls, isEmpty);
    expect(find.textContaining('Reading'), findsNothing);
  });

  testWidgets('reports a picker failure', (tester) async {
    picker.error = PlatformException(
      code: 'camera_access_denied',
      message: 'The user did not allow camera access.',
    );
    await pumpPage(tester);
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(find.text('The user did not allow camera access.'), findsOneWidget);
  });

  test('every sample card is a valid made-up card', () {
    for (final sample in SampleCard.all) {
      final digits = sample.digits;
      var sum = 0;
      for (var i = 0; i < digits.length; i++) {
        var d = int.parse(digits[digits.length - 1 - i]);
        if (i.isOdd) {
          d *= 2;
          if (d > 9) d -= 9;
        }
        sum += d;
      }
      expect(sum % 10, 0, reason: '${sample.title} passes the Luhn check');
    }
    expect(
      SampleCard.all.map((sample) => sample.layout).toSet(),
      hasLength(3),
      reason: 'row, column and grid',
    );
  });
}
