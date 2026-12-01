import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('covers a taller viewport, cropping the sides', () {
    final geometry = PreviewGeometry(
      viewport: const Size(400, 900),
      aspectRatio: 9 / 16,
    );
    expect(geometry.image.height, 900);
    expect(geometry.image.width, closeTo(506.25, 1e-9));
    expect(geometry.image.left, closeTo(-53.125, 1e-9));
    expect(geometry.image.top, 0);
  });

  test('covers a wider viewport, cropping top and bottom', () {
    final geometry = PreviewGeometry(
      viewport: const Size(400, 600),
      aspectRatio: 9 / 16,
    );
    expect(geometry.image.width, 400);
    expect(geometry.image.top, lessThan(0));
    expect(geometry.image.center.dy, closeTo(300, 1e-9));
  });

  test('converts between view rectangles and image boxes', () {
    final geometry = PreviewGeometry(
      viewport: const Size(400, 900),
      aspectRatio: 9 / 16,
    );
    const box = NormalizedRect(left: 0.25, top: 0.5, width: 0.5, height: 0.1);
    final rect = geometry.fromNormalized(box);
    final back = geometry.toImage(rect);
    expect(back.left, closeTo(0.25, 1e-9));
    expect(back.top, closeTo(0.5, 1e-9));
    expect(back.width, closeTo(0.5, 1e-9));
    expect(back.height, closeTo(0.1, 1e-9));
  });

  test('limits boxes to the image', () {
    final geometry = PreviewGeometry(
      viewport: const Size(400, 900),
      aspectRatio: 9 / 16,
    );
    final box = geometry.toImage(const Rect.fromLTWH(-500, -10, 2000, 100));
    expect(box.left, 0);
    expect(box.top, 0);
    expect(box.width, 1);
  });

  test('places an ID-1 shaped guide above the middle', () {
    final geometry = PreviewGeometry(
      viewport: const Size(390, 844),
      aspectRatio: 9 / 16,
    );
    final landscape = geometry.guide(CardOrientation.landscape);
    expect(
      landscape.width / landscape.height,
      closeTo(PreviewGeometry.cardAspectRatio, 1e-9),
    );
    expect(landscape.center.dx, closeTo(195, 1e-9));
    expect(
      landscape.center.dy,
      closeTo(844 * PreviewGeometry.guideCenter, 1e-9),
    );
    expect(landscape.width, closeTo(390 * 0.88, 1e-9));

    final portrait = geometry.guide(CardOrientation.portrait);
    expect(
      portrait.height / portrait.width,
      closeTo(PreviewGeometry.cardAspectRatio, 1e-9),
    );
    expect(portrait.center.dx, closeTo(landscape.center.dx, 1e-9));
    expect(portrait.center.dy, closeTo(landscape.center.dy, 1e-9));
  });

  test('pads the guide for the region of interest', () {
    final geometry = PreviewGeometry(
      viewport: const Size(390, 844),
      aspectRatio: 9 / 16,
    );
    final guide = geometry.guide(CardOrientation.landscape);
    final region = geometry.regionOfInterest(guide);
    final inner = geometry.toImage(guide);
    expect(region.left, lessThan(inner.left));
    expect(region.top, lessThan(inner.top));
    expect(region.width, greaterThan(inner.width));
    expect(region.height, greaterThan(inner.height));
  });

  test('compares by value', () {
    PreviewGeometry make() =>
        PreviewGeometry(viewport: const Size(10, 20), aspectRatio: 0.5);
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
  });
}
