import 'package:flutter/foundation.dart';

import '../wire.dart';
import 'normalized_box.dart';

/// The camera capture resolution to request. Platforms pick the closest
/// size the camera supports.
enum CameraResolution {
  /// About 1280 × 720.
  medium,

  /// About 1920 × 1080. The default: sharp enough for embossed digits.
  high,

  /// About 3840 × 2160, for devices whose cameras focus poorly up close.
  veryHigh;

  /// Decodes a wire name. Unknown names read as [high].
  static CameraResolution fromWire(Object? value) =>
      values.asNameMap()[value] ?? high;
}

/// How thoroughly the platform recognizes text.
enum RecognitionMode {
  /// Slower and more accurate. The default.
  accurate,

  /// Faster and less accurate, for older devices.
  ///
  /// iOS uses Vision's fast level. Android's ML Kit has a single level and
  /// ignores this.
  fast;

  /// Decodes a wire name. Unknown names read as [accurate].
  static RecognitionMode fromWire(Object? value) =>
      values.asNameMap()[value] ?? accurate;
}

/// How to run a camera scanning session.
@immutable
final class ScannerConfig {
  /// Creates a configuration.
  const ScannerConfig({
    this.resolution = CameraResolution.high,
    this.regionOfInterest,
    this.maxFramesPerSecond = 10,
    this.recognitionMode = RecognitionMode.accurate,
    this.secureScreen = false,
  }) : assert(
         maxFramesPerSecond > 0 && maxFramesPerSecond <= 30,
         'maxFramesPerSecond must be between 1 and 30',
       );

  /// Decodes the wire map written by [toWire].
  factory ScannerConfig.fromWire(Object? value) {
    final map = wireMap(value, 'ScannerConfig');
    final region = map['regionOfInterest'];
    return ScannerConfig(
      resolution: CameraResolution.fromWire(map['resolution']),
      regionOfInterest: region == null ? null : NormalizedBox.fromWire(region),
      maxFramesPerSecond: wireInt(map, 'maxFramesPerSecond', fallback: 10),
      recognitionMode: RecognitionMode.fromWire(map['recognitionMode']),
      secureScreen: wireBool(map, 'secureScreen', fallback: false),
    );
  }

  /// The capture resolution.
  final CameraResolution resolution;

  /// The part of the image to recognize text in, usually the card frame plus
  /// some padding. Null recognizes the whole image.
  final NormalizedBox? regionOfInterest;

  /// The most text recognitions per second. Frames arriving while a
  /// recognition runs are dropped.
  final int maxFramesPerSecond;

  /// How thoroughly to recognize text.
  final RecognitionMode recognitionMode;

  /// Whether to block screenshots and screen recording while scanning.
  ///
  /// Android sets `FLAG_SECURE` on the window. iOS has no equivalent and
  /// ignores this.
  final bool secureScreen;

  /// Encodes as a wire map.
  Map<String, Object?> toWire() => {
    'resolution': resolution.name,
    'regionOfInterest': regionOfInterest?.toWire(),
    'maxFramesPerSecond': maxFramesPerSecond,
    'recognitionMode': recognitionMode.name,
    'secureScreen': secureScreen,
  };

  /// A copy with the given fields replaced.
  ScannerConfig copyWith({
    CameraResolution? resolution,
    NormalizedBox? regionOfInterest,
    int? maxFramesPerSecond,
    RecognitionMode? recognitionMode,
    bool? secureScreen,
  }) => ScannerConfig(
    resolution: resolution ?? this.resolution,
    regionOfInterest: regionOfInterest ?? this.regionOfInterest,
    maxFramesPerSecond: maxFramesPerSecond ?? this.maxFramesPerSecond,
    recognitionMode: recognitionMode ?? this.recognitionMode,
    secureScreen: secureScreen ?? this.secureScreen,
  );

  @override
  bool operator ==(Object other) =>
      other is ScannerConfig &&
      other.resolution == resolution &&
      other.regionOfInterest == regionOfInterest &&
      other.maxFramesPerSecond == maxFramesPerSecond &&
      other.recognitionMode == recognitionMode &&
      other.secureScreen == secureScreen;

  @override
  int get hashCode => Object.hash(
    resolution,
    regionOfInterest,
    maxFramesPerSecond,
    recognitionMode,
    secureScreen,
  );

  @override
  String toString() =>
      'ScannerConfig(${resolution.name}, roi: $regionOfInterest, '
      '$maxFramesPerSecond fps, ${recognitionMode.name}, '
      'secureScreen: $secureScreen)';
}
