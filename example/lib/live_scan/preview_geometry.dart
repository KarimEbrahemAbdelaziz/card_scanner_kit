import 'dart:math' as math;
import 'dart:ui';

import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';

/// Where the camera image lands on screen when it covers the viewport, and
/// conversions between screen rectangles and normalized image boxes.
final class PreviewGeometry {
  /// [aspectRatio] is the displayed image's width over its height.
  factory PreviewGeometry({
    required Size viewport,
    required double aspectRatio,
  }) {
    final viewportRatio = viewport.width / viewport.height;
    final Size imageSize;
    if (viewportRatio > aspectRatio) {
      imageSize = Size(viewport.width, viewport.width / aspectRatio);
    } else {
      imageSize = Size(viewport.height * aspectRatio, viewport.height);
    }
    final image = Rect.fromLTWH(
      (viewport.width - imageSize.width) / 2,
      (viewport.height - imageSize.height) / 2,
      imageSize.width,
      imageSize.height,
    );
    return PreviewGeometry._(viewport, image);
  }

  const PreviewGeometry._(this.viewport, this.image);

  /// The ID-1 card's width over its height (85.60 × 53.98 mm).
  static const cardAspectRatio = 85.60 / 53.98;

  /// The visible area.
  final Size viewport;

  /// The whole camera image in viewport coordinates. It may extend past the
  /// viewport, which crops it.
  final Rect image;

  /// A parser box on screen.
  Rect fromNormalized(NormalizedRect box) => Rect.fromLTWH(
    image.left + box.left * image.width,
    image.top + box.top * image.height,
    box.width * image.width,
    box.height * image.height,
  );

  /// A screen rectangle as a box of the camera image, limited to the image.
  NormalizedBox toImage(Rect rect) {
    final left = ((rect.left - image.left) / image.width).clamp(0.0, 1.0);
    final top = ((rect.top - image.top) / image.height).clamp(0.0, 1.0);
    final right = ((rect.right - image.left) / image.width).clamp(0.0, 1.0);
    final bottom = ((rect.bottom - image.top) / image.height).clamp(0.0, 1.0);
    return NormalizedBox(
      left: left,
      top: top,
      width: right - left,
      height: bottom - top,
    );
  }

  /// The card guide: landscape for most cards, or [portrait] for cards
  /// printed vertically.
  Rect guide({required bool portrait}) {
    final center = Offset(viewport.width / 2, viewport.height * 0.38);
    if (portrait) {
      final height = math.min(
        viewport.height * 0.5,
        viewport.width * 0.62 * cardAspectRatio,
      );
      return Rect.fromCenter(
        center: center,
        width: height / cardAspectRatio,
        height: height,
      );
    }
    final width = math.min(
      viewport.width * 0.88,
      viewport.height * 0.42 * cardAspectRatio,
    );
    return Rect.fromCenter(
      center: center,
      width: width,
      height: width / cardAspectRatio,
    );
  }

  /// The region to recognize text in: the guide plus some padding, so a
  /// card held slightly off-centre is still read.
  NormalizedBox regionOfInterest(Rect guide) =>
      toImage(guide.inflate(guide.shortestSide * 0.12));
}
