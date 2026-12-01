import 'dart:async';

import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'card_scan_error.dart';
import 'card_scan_options.dart';
import 'card_scan_state.dart';
import 'scan_session.dart';

/// Runs a card scan: camera permission, the camera session, frame voting
/// and completion.
///
/// Its [value] is the current [CardScanState]. Show it with a
/// `CardScannerView`, or listen to it to drive your own UI:
///
/// ```dart
/// final controller = CardScannerController();
/// controller.addListener(() {
///   if (controller.value case CardScanCompleted(:final card)) {
///     print(card.number.masked);
///   }
/// });
/// await controller.start();
/// ```
///
/// Listeners are also notified when [options] or [isTorchOn] change.
/// Dispose the controller when you're done with it; that stops the camera.
/// Only one controller should run the camera at a time.
class CardScannerController extends ChangeNotifier
    implements ValueListenable<CardScanState> {
  /// Creates a controller. It does nothing until [start].
  ///
  /// [platform] defaults to `CardScannerPlatform.instance`. [clock] decides
  /// whether an expiry date has passed and defaults to `DateTime.now`.
  CardScannerController({
    this._options = CardScanOptions.standard,
    CardScannerPlatform? platform,
    DateTime Function()? clock,
  }) : _platform = platform ?? CardScannerPlatform.instance,
       _clock = clock ?? DateTime.now {
    _session = _newSession();
  }

  final CardScannerPlatform _platform;
  final DateTime Function() _clock;
  CardScanOptions _options;
  late ScanSession _session;
  CardScanState _value = const CardScanIdle();

  /// The preview of the camera this controller runs, or null.
  ScannerPreview? _preview;

  /// Whether the platform may be running a camera session for this
  /// controller: from the call to start it until it is stopped or fails.
  bool _ownsCamera = false;
  bool _torchOn = false;

  NormalizedBox? _guideRegion;
  NormalizedBox? _sentRegion;
  bool _regionSent = false;

  StreamSubscription<ScannerEvent>? _events;
  Timer? _timeout;

  /// Increases with every [start], [stop] and [dispose], so a slow [start]
  /// can tell that it has been superseded.
  int _generation = 0;
  bool _disposed = false;

  @override
  CardScanState get value => _value;

  /// How the scan behaves.
  CardScanOptions get options => _options;

  /// Changes how the scan behaves.
  ///
  /// - Changing what is read or how it is checked (fields, validation,
  ///   brands, thresholds, policy) forgets the votes so far.
  /// - [CardScanOptions.cardOrientation] and
  ///   [CardScanOptions.restrictToGuide] apply immediately.
  /// - A new timeout applies the next time scanning (re)starts.
  /// - Camera settings (resolution, recognition mode, frame rate, secure
  ///   screen) apply at the next [start].
  set options(CardScanOptions value) {
    if (value == _options) return;
    final previous = _options;
    _options = value;
    if (value.changesVotingFrom(previous)) _restartVoting();
    _syncRegion();
    _notify();
  }

  /// Whether the camera is running.
  bool get isCameraRunning => _preview != null;

  /// Whether the running camera has a torch.
  bool get hasTorch => _preview?.hasTorch ?? false;

  /// Whether the torch is on.
  bool get isTorchOn => _torchOn;

  /// Starts scanning: checks camera permission (asking for it if the system
  /// still allows), starts the camera and reads frames until a card is
  /// read.
  ///
  /// Calling it again restarts with fresh votes and the current [options].
  /// Failures don't throw; they show up as [CardScanFailed].
  Future<void> start() async {
    _checkNotDisposed();
    final generation = ++_generation;
    _cancelTimeout();
    _session = _newSession();
    _preview = null;
    _torchOn = false;
    _set(const CardScanRequestingPermission());
    try {
      var status = await _platform.checkPermission();
      if (!_isCurrent(generation)) return;
      if (status.canRequest) {
        status = await _platform.requestPermission();
        if (!_isCurrent(generation)) return;
      }
      if (_permissionError(status) case final error?) {
        _fail(error);
        return;
      }
      _set(const CardScanStarting());
      _events ??= _platform.events.listen(_onEvent, onError: _onStreamError);
      final region = _desiredRegion;
      _ownsCamera = true;
      final preview = await _platform.start(
        _options.toScannerConfig(regionOfInterest: region),
      );
      if (!_isCurrent(generation)) return;
      _preview = preview;
      _sentRegion = region;
      _regionSent = true;
      _enterScanning();
      _syncRegion();
    } on CardScannerException catch (exception) {
      if (!_isCurrent(generation)) return;
      _fail(CardScanError.fromPlatform(exception));
    }
  }

  /// Stops reading frames. The camera preview keeps running. Does nothing
  /// unless scanning.
  Future<void> pause() async {
    if (_value case CardScanScanning(:final preview, :final progress)) {
      _cancelTimeout();
      _set(CardScanPaused(preview: preview, progress: progress));
      await _quietly(() => _platform.setPaused(paused: true));
    }
  }

  /// Reads frames again after [pause]. Does nothing unless paused.
  Future<void> resume() async {
    if (_value is CardScanPaused && _preview != null) {
      _enterScanning();
      await _quietly(() => _platform.setPaused(paused: false));
    }
  }

  /// Forgets the votes so far, to scan another card.
  ///
  /// After a scan completed, or failed while the camera kept running (a
  /// timeout or an expired card), scanning resumes on the running camera.
  /// When the camera isn't running, use [start] instead.
  Future<void> reset() async {
    _session = _newSession();
    switch (_value) {
      case CardScanScanning(:final preview, :final interrupted):
        _set(
          CardScanScanning(
            preview: preview,
            progress: _session.progress,
            interrupted: interrupted,
          ),
        );
        if (!interrupted) _startTimeout();
      case CardScanPaused(:final preview):
        _set(CardScanPaused(preview: preview, progress: _session.progress));
      case CardScanCompleted() || CardScanFailed() when _preview != null:
        _enterScanning();
        await _quietly(() => _platform.setPaused(paused: false));
      case _:
        break;
    }
  }

  /// Stops the camera and returns to [CardScanIdle].
  Future<void> stop() async {
    if (_disposed) return;
    _generation++;
    _cancelTimeout();
    _session = _newSession();
    _preview = null;
    _torchOn = false;
    _regionSent = false;
    _set(const CardScanIdle());
    final events = _events;
    _events = null;
    await events?.cancel();
    await _releaseCamera();
  }

  /// Turns the torch on or off. Does nothing while the camera isn't
  /// running.
  ///
  /// Throws a [CardScanUnsupported] when the camera has no torch.
  Future<void> setTorch(bool enabled) async {
    if (_preview == null || enabled == _torchOn) return;
    try {
      await _platform.setTorch(enabled: enabled);
    } on CardScannerException catch (exception) {
      throw CardScanError.fromPlatform(exception);
    }
    if (_preview == null || _disposed) return;
    _torchOn = enabled;
    _notify();
  }

  /// Turns the torch on if it's off, and off if it's on.
  Future<void> toggleTorch() => setTorch(!_torchOn);

  /// Opens this app's page in the system Settings app, where the user can
  /// allow camera access after denying it. Returns whether it opened.
  Future<bool> openAppSettings() async {
    try {
      return await _platform.openAppSettings();
    } on CardScannerException {
      return false;
    }
  }

  /// Reports which part of the camera image the card guide covers, plus some
  /// padding. Text is recognized only there while
  /// [CardScanOptions.restrictToGuide] is on.
  ///
  /// `CardScannerView` calls this after every layout. Call it yourself only
  /// when you render the camera preview without `CardScannerView`.
  void setGuideRegion(NormalizedBox? region) {
    _guideRegion = region;
    _syncRegion();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    _cancelTimeout();
    unawaited(_events?.cancel());
    _events = null;
    unawaited(_releaseCamera());
    super.dispose();
  }

  ScanSession _newSession() => ScanSession(
    parser: _options.parser,
    thresholds: _options.thresholds,
    policy: _options.effectivePolicy,
    clock: _clock,
  );

  NormalizedBox? get _desiredRegion =>
      _options.restrictToGuide ? _guideRegion : null;

  bool _isCurrent(int generation) => !_disposed && generation == _generation;

  static CardScanError? _permissionError(ScannerPermissionStatus status) =>
      switch (status) {
        ScannerPermissionStatus.granted => null,
        ScannerPermissionStatus.restricted =>
          const CardScanPermissionRestricted(),
        ScannerPermissionStatus.permanentlyDenied =>
          const CardScanPermissionDenied(permanently: true),
        ScannerPermissionStatus.notDetermined ||
        ScannerPermissionStatus.denied => const CardScanPermissionDenied(),
      };

  void _onEvent(ScannerEvent event) {
    if (_disposed) return;
    switch (event) {
      case RecognizedTextEvent(:final frame):
        _onFrame(frame);
      case ScannerInterruptedEvent():
        if (_value case CardScanScanning(
          :final preview,
          :final progress,
          :final lastStep,
          interrupted: false,
        )) {
          _cancelTimeout();
          _set(
            CardScanScanning(
              preview: preview,
              progress: progress,
              lastStep: lastStep,
              interrupted: true,
            ),
          );
        }
      case ScannerResumedEvent():
        if (_value case CardScanScanning(
          :final preview,
          :final progress,
          :final lastStep,
          interrupted: true,
        )) {
          _set(
            CardScanScanning(
              preview: preview,
              progress: progress,
              lastStep: lastStep,
            ),
          );
          _startTimeout();
        }
      case ScannerErrorEvent(:final error):
        if (!_ownsCamera) return;
        // The platform stops the session after an error.
        _ownsCamera = false;
        _fail(CardScanError.fromPlatform(error));
    }
  }

  void _onStreamError(Object error) {
    if (_disposed || !_ownsCamera) return;
    _fail(CardScanUnknownError('Event stream failed', error));
  }

  void _onFrame(RecognizedTextFrame frame) {
    final state = _value;
    if (state is! CardScanScanning) return;
    final step = _session.add(frame);
    final card = step.card;
    if (card == null) {
      _set(
        CardScanScanning(
          preview: state.preview,
          progress: step.progress,
          lastStep: step,
          interrupted: state.interrupted,
        ),
      );
      return;
    }
    if (!_options.acceptExpired &&
        (card.expiry?.isExpired(now: _clock()) ?? false)) {
      _fail(CardScanCardExpired(card), keepCamera: true);
      return;
    }
    _cancelTimeout();
    _set(CardScanCompleted(card, preview: _preview));
    if (_options.haptics) unawaited(HapticFeedback.mediumImpact());
    unawaited(_quietly(() => _platform.setPaused(paused: true)));
  }

  void _enterScanning() {
    _set(CardScanScanning(preview: _preview!, progress: _session.progress));
    _startTimeout();
  }

  void _restartVoting() {
    _session = _newSession();
    switch (_value) {
      case CardScanScanning(:final preview, :final interrupted):
        _value = CardScanScanning(
          preview: preview,
          progress: _session.progress,
          interrupted: interrupted,
        );
      case CardScanPaused(:final preview):
        _value = CardScanPaused(preview: preview, progress: _session.progress);
      case _:
        break;
    }
  }

  /// Fails the scan. Unless [keepCamera], the camera is released.
  void _fail(CardScanError error, {bool keepCamera = false}) {
    _cancelTimeout();
    if (keepCamera) {
      _set(CardScanFailed(error, preview: _preview));
      unawaited(_quietly(() => _platform.setPaused(paused: true)));
      return;
    }
    _preview = null;
    _torchOn = false;
    _set(CardScanFailed(error));
    unawaited(_releaseCamera());
  }

  void _startTimeout() {
    _cancelTimeout();
    final timeout = _options.timeout;
    if (timeout == null) return;
    _timeout = Timer(timeout, () {
      if (_value is CardScanScanning) {
        _fail(CardScanTimeout(timeout), keepCamera: true);
      }
    });
  }

  void _cancelTimeout() {
    _timeout?.cancel();
    _timeout = null;
  }

  void _syncRegion() {
    if (_preview == null || _disposed) return;
    final region = _desiredRegion;
    if (_regionSent && region == _sentRegion) return;
    _regionSent = true;
    _sentRegion = region;
    unawaited(_quietly(() => _platform.setRegionOfInterest(region)));
  }

  Future<void> _releaseCamera() async {
    if (!_ownsCamera) return;
    _ownsCamera = false;
    await _quietly(_platform.stop);
  }

  /// Runs a best-effort platform call, ignoring failures such as a session
  /// that stopped in the meantime.
  static Future<void> _quietly(Future<void> Function() call) async {
    try {
      await call();
    } on CardScannerException {
      // The session state has moved on; nothing to report.
    }
  }

  void _set(CardScanState state) {
    if (_disposed) return;
    _value = state;
    notifyListeners();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _checkNotDisposed() {
    if (_disposed) {
      throw StateError('A CardScannerController was used after dispose().');
    }
  }
}
