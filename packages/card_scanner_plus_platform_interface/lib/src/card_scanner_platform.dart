import 'package:flutter/foundation.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'method_channel_card_scanner.dart';
import 'types/normalized_box.dart';
import 'types/recognized_text.dart';
import 'types/scanner_config.dart';
import 'types/scanner_event.dart';
import 'types/scanner_permission_status.dart';
import 'types/scanner_preview.dart';

/// What a native implementation of `card_scanner_plus` provides.
///
/// The platform runs the camera and recognizes text. It never parses card
/// data; that happens in Dart, so every platform behaves the same.
///
/// Implementations must `extend` this class (not `implement` it), so new
/// methods can be added without breaking them. Methods throw a
/// `CardScannerException` on failure.
abstract class CardScannerPlatform extends PlatformInterface {
  /// Constructs a platform implementation.
  CardScannerPlatform() : super(token: _token);

  static final Object _token = Object();

  static CardScannerPlatform _instance = MethodChannelCardScanner();

  /// The implementation in use. Defaults to [MethodChannelCardScanner],
  /// which both the iOS and Android packages serve.
  static CardScannerPlatform get instance => _instance;

  /// Replaces the implementation, for example with a fake in tests.
  static set instance(CardScannerPlatform instance) {
    PlatformInterface.verify(instance, _token);
    _instance = instance;
  }

  /// The current camera permission, without prompting.
  Future<ScannerPermissionStatus> checkPermission() =>
      throw UnimplementedError('checkPermission() has not been implemented.');

  /// Prompts for camera permission if the system still allows it, and
  /// returns the resulting status.
  Future<ScannerPermissionStatus> requestPermission() =>
      throw UnimplementedError('requestPermission() has not been implemented.');

  /// Opens this app's page in the system Settings app, where the user can
  /// grant camera access after denying it. Returns whether it opened.
  Future<bool> openAppSettings() =>
      throw UnimplementedError('openAppSettings() has not been implemented.');

  /// Starts the camera and text recognition.
  ///
  /// Listen to [events] before calling this, or the first frames are lost.
  /// Starting a running session restarts it with the new [config].
  Future<ScannerPreview> start(ScannerConfig config) =>
      throw UnimplementedError('start() has not been implemented.');

  /// Stops the camera, turns the torch off and releases the preview texture.
  /// Does nothing when no session is running.
  Future<void> stop() =>
      throw UnimplementedError('stop() has not been implemented.');

  /// Pauses or resumes text recognition. The preview keeps running.
  Future<void> setPaused({required bool paused}) =>
      throw UnimplementedError('setPaused() has not been implemented.');

  /// Turns the torch on or off.
  Future<void> setTorch({required bool enabled}) =>
      throw UnimplementedError('setTorch() has not been implemented.');

  /// Limits text recognition to [region] of the upright image, or the whole
  /// image when null. Also moves the focus and exposure point to its centre.
  Future<void> setRegionOfInterest(NormalizedBox? region) =>
      throw UnimplementedError(
        'setRegionOfInterest() has not been implemented.',
      );

  /// Recognizes the text in a still image (JPEG, PNG or HEIC bytes). Does
  /// not need a running session or camera permission.
  Future<RecognizedTextFrame> recognizeImage(Uint8List bytes) =>
      throw UnimplementedError('recognizeImage() has not been implemented.');

  /// Recognized frames, interruptions and failures of the running session.
  ///
  /// A broadcast stream. Failures arrive as `ScannerErrorEvent`s rather than
  /// stream errors.
  Stream<ScannerEvent> get events =>
      throw UnimplementedError('events has not been implemented.');
}
