import 'dart:async';
import 'dart:collection';

import 'package:card_scanner_plus/card_scanner_plus.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'permission_message.dart';
import 'result_sheet.dart';
import 'scan_message_view.dart';
import 'scan_panel.dart';
import 'scanner_stage.dart';

enum _Phase { starting, permissionDenied, failed, scanning, complete }

/// A minimal live scanner built directly on the platform interface and
/// [ScanSession], with debug overlays for on-device tuning.
///
/// Milestone 4 replaces the plumbing here with `CardScannerController` and
/// `CardScannerView`.
class LiveScanPage extends StatefulWidget {
  const LiveScanPage({super.key});

  @override
  State<LiveScanPage> createState() => _LiveScanPageState();
}

class _LiveScanPageState extends State<LiveScanPage> {
  final CardScannerPlatform _platform = CardScannerPlatform.instance;
  StreamSubscription<ScannerEvent>? _events;

  _Phase _phase = _Phase.starting;
  ScannerPermissionStatus? _permission;
  CardScannerException? _error;
  ScannerPreview? _preview;

  ScanOptions _options = const ScanOptions();
  late ScanSession _session = _newSession();
  ScanStep? _step;
  bool _torch = false;
  bool _interrupted = false;

  NormalizedBox? _sentRegion;
  bool _regionSent = false;
  final Queue<Duration> _frameTimes = Queue();
  double? _fps;

  @override
  void initState() {
    super.initState();
    _events = _platform.events.listen(_onEvent);
    unawaited(_start());
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    unawaited(_platform.stop());
    super.dispose();
  }

  ScanSession _newSession() =>
      ScanSession(parser: CardTextParser(validation: _options.validation));

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.starting;
      _error = null;
    });
    try {
      var status = await _platform.checkPermission();
      if (status.canRequest) status = await _platform.requestPermission();
      if (!mounted) return;
      if (status != ScannerPermissionStatus.granted) {
        setState(() {
          _phase = _Phase.permissionDenied;
          _permission = status;
        });
        return;
      }
      final preview = await _platform.start(const ScannerConfig());
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _phase = _Phase.scanning;
        _regionSent = false;
        _torch = false;
      });
    } on CardScannerException catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _error = error;
      });
    }
  }

  void _onEvent(ScannerEvent event) {
    if (!mounted) return;
    switch (event) {
      case RecognizedTextEvent(:final frame):
        _onFrame(frame);
      case ScannerInterruptedEvent():
        setState(() => _interrupted = true);
      case ScannerResumedEvent():
        setState(() => _interrupted = false);
      case ScannerErrorEvent(:final error):
        setState(() {
          _phase = _Phase.failed;
          _error = error;
        });
    }
  }

  void _onFrame(RecognizedTextFrame frame) {
    if (_phase != _Phase.scanning) return;
    _frameTimes.addLast(frame.timestamp);
    while (_frameTimes.length > 1 &&
        frame.timestamp - _frameTimes.first > const Duration(seconds: 2)) {
      _frameTimes.removeFirst();
    }
    final span = frame.timestamp - _frameTimes.first;
    final step = _session.add(frame);
    setState(() {
      _step = step;
      _fps = span > Duration.zero
          ? (_frameTimes.length - 1) * 1000 / span.inMilliseconds
          : null;
    });
    if (step.card case final card?) unawaited(_complete(card));
  }

  Future<void> _complete(ScannedCard card) async {
    setState(() => _phase = _Phase.complete);
    unawaited(HapticFeedback.mediumImpact());
    await _platform.setPaused(paused: true);
    if (!mounted) return;
    final again = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ResultSheet(card: card),
    );
    if (!mounted) return;
    if (again ?? true) {
      _reset();
      await _platform.setPaused(paused: false);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _reset() {
    setState(() {
      _session = _newSession();
      _step = null;
      _phase = _Phase.scanning;
    });
  }

  Future<void> _toggleTorch() async {
    final enabled = !_torch;
    try {
      await _platform.setTorch(enabled: enabled);
      setState(() => _torch = enabled);
    } on CardScannerException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'The torch is not available')),
      );
    }
  }

  void _setOptions(ScanOptions options) {
    final validationChanged = options.validation != _options.validation;
    setState(() {
      _options = options;
      if (validationChanged) {
        _session = _newSession();
        _step = null;
      }
    });
  }

  /// Sends the region of interest after layout, whenever it changes.
  void _syncRegion(NormalizedBox? region) {
    if (_phase != _Phase.scanning) return;
    if (_regionSent && region == _sentRegion) return;
    _regionSent = true;
    _sentRegion = region;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        _platform.setRegionOfInterest(region).catchError((Object _) {}),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Live scan'),
        actions: [
          if (_preview?.hasTorch ?? false)
            IconButton(
              tooltip: _torch ? 'Turn torch off' : 'Turn torch on',
              onPressed: _phase == _Phase.scanning ? _toggleTorch : null,
              icon: Icon(
                _torch
                    ? Icons.flashlight_on_rounded
                    : Icons.flashlight_off_rounded,
              ),
            ),
        ],
      ),
      body: switch (_phase) {
        _Phase.starting => const Center(child: CircularProgressIndicator()),
        _Phase.permissionDenied => ColoredBox(
          color: colors.surface,
          child: PermissionMessage(
            status: _permission,
            onRetry: _start,
            onOpenSettings: () => unawaited(_platform.openAppSettings()),
          ),
        ),
        _Phase.failed => ColoredBox(
          color: colors.surface,
          child: ScanMessageView(
            icon: Icons.videocam_off_rounded,
            title: 'The camera could not start',
            message: _error?.message ?? _error?.code.name ?? 'Unknown error',
            actionLabel: 'Try again',
            onAction: _start,
          ),
        ),
        _Phase.scanning || _Phase.complete => ScannerStage(
          preview: _preview!,
          progress: _step?.progress ?? _session.progress,
          step: _step,
          options: _options,
          interrupted: _interrupted,
          framesPerSecond: _fps,
          onOptionsChanged: _setOptions,
          onReset: _reset,
          onRegionOfInterest: _syncRegion,
        ),
      },
    );
  }
}
