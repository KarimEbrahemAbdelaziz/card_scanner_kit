import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test file in this folder.
///
/// Golden images are rendered on macOS, so they are compared only there.
/// Even other Macs (such as CI runners) anti-alias a few edge pixels
/// differently, so a golden may differ by up to [_tolerance] of its pixels;
/// a moved or restyled widget changes far more and still fails. On Linux and
/// Windows the images are still rendered, so rendering errors fail, but not
/// compared.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final comparator = goldenFileComparator;
  if (comparator is LocalFileComparator) {
    goldenFileComparator = Platform.isMacOS
        ? _TolerantGoldenComparator(
            comparator.basedir.resolve('flutter_test_config.dart'),
          )
        : _RenderOnlyComparator();
  }
  await testMain();
}

/// 0.1% of the pixels.
const _tolerance = 0.001;

class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

/// Accepts every image without comparing, and never writes goldens.
class _RenderOnlyComparator extends GoldenFileComparator {
  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async => true;

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {}
}
