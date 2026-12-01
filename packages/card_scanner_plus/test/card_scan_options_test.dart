import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the standard options read every field and require the number', () {
    const options = CardScanOptions.standard;
    expect(options.fields, CardField.values);
    expect(options.validation, CardValidation.strict);
    expect(options.timeout, isNull);
    expect(options.acceptExpired, isTrue);
    expect(options.cardOrientation, CardOrientation.landscape);
    expect(options.restrictToGuide, isTrue);
    final policy = options.effectivePolicy as RequiredFieldsPolicy;
    expect(policy.required, {CardField.number});
    expect(policy.optional, {CardField.expiry, CardField.holderName});
    expect(policy.gracePeriod, const Duration(milliseconds: 1500));
  });

  test('the number is always read and required', () {
    const options = CardScanOptions(
      requiredFields: {CardField.expiry},
      optionalFields: {},
    );
    expect(options.fields, [CardField.number, CardField.expiry]);
    expect((options.effectivePolicy as RequiredFieldsPolicy).required, {
      CardField.number,
      CardField.expiry,
    });
  });

  test('a custom policy replaces the field rules', () {
    const policy = RequiredFieldsPolicy(required: {CardField.holderName});
    expect(const CardScanOptions(policy: policy).effectivePolicy, policy);
  });

  test('builds the parser and the camera configuration', () {
    final registry = CardBrandRegistry.standard.without(CardBrand.maestro);
    final options = CardScanOptions(
      validation: CardValidation.lenient,
      brands: registry,
      resolution: CameraResolution.medium,
      recognitionMode: RecognitionMode.fast,
      maxFramesPerSecond: 4,
      secureScreen: true,
    );
    expect(options.parser.validation, CardValidation.lenient);
    expect(options.parser.brands, registry);
    const region = NormalizedBox(left: 0, top: 0, width: 1, height: 0.5);
    final config = options.toScannerConfig(regionOfInterest: region);
    expect(config.resolution, CameraResolution.medium);
    expect(config.recognitionMode, RecognitionMode.fast);
    expect(config.maxFramesPerSecond, 4);
    expect(config.secureScreen, isTrue);
    expect(config.regionOfInterest, region);
  });

  test('copies with changes and compares by value', () {
    const options = CardScanOptions.standard;
    final copy = options.copyWith(
      timeout: const Duration(seconds: 20),
      cardOrientation: CardOrientation.portrait,
    );
    expect(copy.timeout, const Duration(seconds: 20));
    expect(copy.cardOrientation, CardOrientation.portrait);
    expect(copy.validation, options.validation);
    expect(copy, isNot(options));
    expect(
      copy,
      CardScanOptions(
        requiredFields: {...options.requiredFields},
        timeout: const Duration(seconds: 20),
        cardOrientation: CardOrientation.portrait,
      ),
    );
    expect(copy.hashCode, copy.copyWith().hashCode);
  });

  test('knows which changes invalidate the votes', () {
    const options = CardScanOptions.standard;
    expect(
      options
          .copyWith(validation: CardValidation.lenient)
          .changesVotingFrom(options),
      isTrue,
    );
    expect(
      options
          .copyWith(requiredFields: {CardField.number, CardField.expiry})
          .changesVotingFrom(options),
      isTrue,
    );
    expect(
      options.copyWith(gracePeriod: Duration.zero).changesVotingFrom(options),
      isTrue,
    );
    expect(
      options
          .copyWith(
            cardOrientation: CardOrientation.portrait,
            restrictToGuide: false,
            timeout: const Duration(seconds: 1),
            haptics: false,
          )
          .changesVotingFrom(options),
      isFalse,
    );
  });

  test('flips the card orientation', () {
    expect(CardOrientation.landscape.flipped, CardOrientation.portrait);
    expect(CardOrientation.portrait.flipped, CardOrientation.landscape);
  });
}
