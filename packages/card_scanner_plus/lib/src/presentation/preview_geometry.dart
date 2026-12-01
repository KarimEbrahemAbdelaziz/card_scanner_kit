import 'dart:math' as math;
import 'dart:ui';

import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';

import '../application/card_scan_options.dart';

/// Where the camera image lands in a view it covers, where the card guide
/// sits, and conversions between view rectangles and normalized image
/// boxes.
///
/// `CardScannerView` uses it to lay out the preview and the guide. Use it
/// in a custom overlay to draw the recognized text boxes:
///
/// ```dart
/// final geometry = PreviewGeometry(
///   viewport: size,
///   aspectRatio: state.preview!.displayAspectRatio,
/// );
/// final rect = geometry.fromNormalized(line.box);
/// ```
@immutable
final class PreviewGeometry {
  /// The geometry of an image with [aspectRatio] (width over height)
  /// covering [viewport], cropped evenly on the overflowing sides.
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

  /// An ID-1 card's width over its height (85.60 × 53.98 mm).
  static const cardAspectRatio = 85.60 / 53.98;

  /// How far below the top of the view the guide's centre sits, as a
  /// fraction of the view's height. Above the middle, to leave room for
  /// the hint and field chips under it.
  static const guideCenter = 0.4;

  /// How much of the guide's shorter side is added around it for text
  /// recognition, so a card held slightly off-centre is still read.
  static const regionPadding = 0.12;

  /// The visible area.
  final Size viewport;

  /// The whole camera image in view coordinates. It may extend past the
  /// viewport, which crops it.
  final Rect image;

  /// A normalized image box in view coordinates.
  Rect fromNormalized(NormalizedRect box) => Rect.fromLTWH(
    image.left + box.left * image.width,
    image.top + box.top * image.height,
    box.width * image.width,
    box.height * image.height,
  );

  /// A view rectangle as a normalized box of the camera image, limited to
  /// the image.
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

  /// The card guide for a card in [orientation], centred horizontally.
  Rect guide(CardOrientation orientation) {
    final center = Offset(viewport.width / 2, viewport.height * guideCenter);
    switch (orientation) {
      case CardOrientation.portrait:
        final height = math.min(
          viewport.height * 0.5,
          viewport.width * 0.62 * cardAspectRatio,
        );
        return Rect.fromCenter(
          center: center,
          width: height / cardAspectRatio,
          height: height,
        );
      case CardOrientation.landscape:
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
  }

  /// The region to recognize text in for [guide]: the guide plus
  /// [regionPadding].
  NormalizedBox regionOfInterest(Rect guide) =>
      toImage(guide.inflate(guide.shortestSide * regionPadding));

  @override
  bool operator ==(Object other) =>
      other is PreviewGeometry &&
      other.viewport == viewport &&
      other.image == image;

  @override
  int get hashCode => Object.hash(viewport, image);

  @override
  String toString() => 'PreviewGeometry($viewport, image: $image)';
}
