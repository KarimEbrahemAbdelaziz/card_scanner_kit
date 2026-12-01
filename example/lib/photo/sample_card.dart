import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:flutter/foundation.dart';

/// How a sample card is drawn.
enum SampleDesign { classic, mada, dark, gold }

/// A made-up card to scan as a photo, for simulators and emulators without a
/// real card in front of the camera.
///
/// The numbers are public test numbers, or invented and Luhn-valid. None is
/// a real card.
@immutable
final class SampleCard {
  const SampleCard({
    required this.title,
    required this.subtitle,
    required this.design,
    required this.layout,
    required this.groups,
    required this.holderName,
    this.expiry = '08/29',
  });

  final String title;
  final String subtitle;
  final SampleDesign design;
  final CardNumberLayout layout;

  /// The number's printed groups, for example `['4242', '4242', …]`.
  final List<String> groups;
  final String holderName;
  final String expiry;

  /// The number as plain digits.
  String get digits => groups.join();

  static const all = [
    SampleCard(
      title: 'Classic',
      subtitle: 'Single row · Visa',
      design: SampleDesign.classic,
      layout: CardNumberLayout.row,
      groups: ['4242', '4242', '4242', '4242'],
      holderName: 'JANE DOE',
    ),
    SampleCard(
      title: 'Mada back',
      subtitle: 'Boxed single column · mada',
      design: SampleDesign.mada,
      layout: CardNumberLayout.column,
      // Invented: a Mada prefix, then made-up digits and a Luhn check digit.
      groups: ['5081', '6000', '2468', '0132'],
      holderName: 'SARA ALI',
      expiry: '11/28',
    ),
    SampleCard(
      title: 'Platinum',
      subtitle: '2 × 2 · Mastercard',
      design: SampleDesign.dark,
      layout: CardNumberLayout.grid,
      groups: ['5555', '5555', '5555', '4444'],
      holderName: 'OMAR HASSAN',
      expiry: '03/30',
    ),
    SampleCard(
      title: 'Gold',
      subtitle: 'Single row 4-6-5 · Amex',
      design: SampleDesign.gold,
      layout: CardNumberLayout.row,
      groups: ['3782', '822463', '10005'],
      holderName: 'JOHN SMITH',
      expiry: '05/27',
    ),
  ];
}
