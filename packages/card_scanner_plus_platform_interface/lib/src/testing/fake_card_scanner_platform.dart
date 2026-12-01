import 'dart:async';

import 'package:flutter/foundation.dart';

import '../card_scanner_platform.dart';
import '../types/card_scanner_exception.dart';
import '../types/normalized_box.dart';
import '../types/recognized_text.dart';
import '../types/scanner_config.dart';
import '../types/scanner_event.dart';
import '../types/scanner_permission_status.dart';
import '../types/scanner_preview.dart';

/// An in-memory [CardScannerPlatform] for tests, with no camera.
///
/// It follows the same rules as the native implementations: [start] needs
/// camera permission, session calls need a running session, and frames are
/// only delivered while the session runs and isn't paused.
///
/// ```dart
/// final fake = FakeCardScannerPlatform();
/// CardScannerPlatform.instance = fake;
/// // … start scanning through the app-facing API, then:
/// fake.emitLines([RecognizedTextLine('4242 4242 4242 4242', box)]);
/// ```
class FakeCardScannerPlatform extends CardScannerPlatform {
  /// Creates a fake with granted permission and a 1920×1080 preview.
  FakeCardScannerPlatform({
    this.permission = ScannerPermissionStatus.granted,
    this.permissionAfterRequest = ScannerPermissionStatus.granted,
    this.preview = const ScannerPreview(
      textureId: 1,
      width: 1920,
      height: 1080,
      hasTorch: true,
    ),
  });

  /// The status [checkPermission] returns.
  ScannerPermissionStatus permission;

  /// The status [permission] changes to when [requestPermission] prompts.
  ScannerPermissionStatus permissionAfterRequest;

  /// The preview [start] returns.
  ScannerPreview preview;

  /// When set, [start] throws it.
  CardScannerException? startError;

  /// What [recognizeImage] returns. Defaults to a frame without lines.
  RecognizedTextFrame imageResult = const RecognizedTextFrame(lines: []);

  /// When set, [recognizeImage] throws it.
  CardScannerException? imageError;

  /// What [openAppSettings] returns.
  bool openSettingsResult = true;

  /// The name of every method called, in order.
  final List<String> calls = [];

  /// The configuration of the running session, or of the last one.
  ScannerConfig? config;

  /// The bytes passed to the last [recognizeImage] call.
  Uint8List? lastImage;

  /// How many times [openAppSettings] was called.
  int settingsOpened = 0;

  bool _running = false;
  bool _paused = false;
  bool _torch = false;
  NormalizedBox? _region;
  Duration _clock = Duration.zero;
  final StreamController<ScannerEvent> _events =
      StreamController<ScannerEvent>.broadcast();

  /// Whether a session is running.
  bool get isRunning => _running;

  /// Whether recognition is paused.
  bool get isPaused => _paused;

  /// Whether the torch is on.
  bool get isTorchOn => _torch;

  /// The current region of interest.
  NormalizedBox? get regionOfInterest => _region;

  /// Whether anything listens to [events].
  bool get hasListeners => _events.hasListener;

  @override
  Future<ScannerPermissionStatus> checkPermission() async {
    calls.add('checkPermission');
    return permission;
  }

  @override
  Future<ScannerPermissionStatus> requestPermission() async {
    calls.add('requestPermission');
    if (permission.canRequest) permission = permissionAfterRequest;
    return permission;
  }

  @override
  Future<bool> openAppSettings() async {
    calls.add('openAppSettings');
    settingsOpened++;
    return openSettingsResult;
  }

  @override
  Future<ScannerPreview> start(ScannerConfig config) async {
    calls.add('start');
    if (startError case final error?) throw error;
    switch (permission) {
      case ScannerPermissionStatus.granted:
        break;
      case ScannerPermissionStatus.restricted:
        throw const CardScannerException(ScannerErrorCode.permissionRestricted);
      case ScannerPermissionStatus.notDetermined ||
          ScannerPermissionStatus.denied ||
          ScannerPermissionStatus.permanentlyDenied:
        throw const CardScannerException(ScannerErrorCode.permissionDenied);
    }
    this.config = config;
    _running = true;
    _paused = false;
    _torch = false;
    _region = config.regionOfInterest;
    _clock = Duration.zero;
    return preview;
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    _running = false;
    _paused = false;
    _torch = false;
  }

  @override
  Future<void> setPaused({required bool paused}) async {
    calls.add('setPaused');
    _requireRunning();
    _paused = paused;
  }

  @override
  Future<void> setTorch({required bool enabled}) async {
    calls.add('setTorch');
    _requireRunning();
    if (enabled && !preview.hasTorch) {
      throw const CardScannerException(
        ScannerErrorCode.unsupported,
        'This camera has no torch',
      );
    }
    _torch = enabled;
  }

  @override
  Future<void> setRegionOfInterest(NormalizedBox? region) async {
    calls.add('setRegionOfInterest');
    _requireRunning();
    _region = region;
  }

  @override
  Future<RecognizedTextFrame> recognizeImage(Uint8List bytes) async {
    calls.add('recognizeImage');
    lastImage = bytes;
    if (imageError case final error?) throw error;
    return imageResult;
  }

  @override
  Stream<ScannerEvent> get events => _events.stream;

  /// Delivers [frame] if the session is running and not paused. Returns
  /// whether it was delivered.
  bool emitFrame(RecognizedTextFrame frame) {
    if (!_running || _paused) return false;
    _events.add(RecognizedTextEvent(frame));
    return true;
  }

  /// Delivers a frame of [lines], timestamped [interval] after the previous
  /// one. Returns whether it was delivered.
  bool emitLines(
    List<RecognizedTextLine> lines, {
    Duration interval = const Duration(milliseconds: 100),
  }) {
    if (!_running || _paused) return false;
    final frame = RecognizedTextFrame(
      lines: lines,
      imageWidth: preview.width.round(),
      imageHeight: preview.height.round(),
      timestamp: _clock,
    );
    _clock += interval;
    return emitFrame(frame);
  }

  /// Delivers [frames] one by one, [interval] apart, as a camera would.
  ///
  /// Works with fake time (`fakeAsync`, widget tests). Returns how many
  /// frames were delivered.
  Future<int> replay(
    Iterable<RecognizedTextFrame> frames, {
    Duration interval = const Duration(milliseconds: 100),
  }) async {
    var delivered = 0;
    for (final frame in frames) {
      await Future<void>.delayed(interval);
      if (emitFrame(frame)) delivered++;
    }
    return delivered;
  }

  /// Reports that another app took the camera, or another [reason].
  void emitInterrupted([
    ScannerInterruptionReason reason = ScannerInterruptionReason.cameraInUse,
  ]) => _events.add(ScannerInterruptedEvent(reason));

  /// Reports that frames resume after an interruption.
  void emitResumed() => _events.add(const ScannerResumedEvent());

  /// Reports a session failure and stops the session, as the platforms do.
  void emitError(CardScannerException error) {
    _running = false;
    _paused = false;
    _torch = false;
    _events.add(ScannerErrorEvent(error));
  }

  /// Closes the event stream.
  Future<void> dispose() => _events.close();

  void _requireRunning() {
    if (!_running) {
      throw const CardScannerException(ScannerErrorCode.notStarted);
    }
  }
}
