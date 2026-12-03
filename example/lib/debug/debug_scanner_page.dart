import 'dart:async';
import 'dart:collection';

import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings_scope.dart';
import '../result/result_page.dart';
import 'debug_overlay.dart';
import 'debug_overlay_painter.dart';
import 'scan_panel.dart';

/// A live scanner for on-device tuning: the library's [CardScannerView]
/// with a custom overlay that adds debug boxes, and a panel with the votes,
/// timings and switches.
///
/// It also shows integration level 2: the page owns a
/// [CardScannerController] and reacts to its states.
class DebugScannerPage extends StatefulWidget {
  const DebugScannerPage({super.key});

  @override
  State<DebugScannerPage> createState() => _DebugScannerPageState();
}

class _DebugScannerPageState extends State<DebugScannerPage> {
  late final CardScannerController _controller;
  DebugOptions _debug = const DebugOptions();

  /// The progress to show in the panel; kept while the result sheet is up.
  ScanProgress? _progress;
  ScanStep? _step;
  final Queue<Duration> _frameTimes = Queue();
  double? _fps;
  bool _showingResult = false;

  @override
  void initState() {
    super.initState();
    _controller = CardScannerController(
      options: SettingsScope.read(context).toScanOptions(),
    );
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  void _onChanged() {
    final state = _controller.value;
    setState(() {
      _progress = state.progress ?? _progress;
      if (state case CardScanScanning(
        :final lastStep?,
      ) when !identical(lastStep, _step)) {
        _step = lastStep;
        _countFrame(lastStep.frame.timestamp);
      }
    });
    if (state case CardScanCompleted(:final card) when !_showingResult) {
      unawaited(_showResult(card));
    }
  }

  void _countFrame(Duration timestamp) {
    _frameTimes.addLast(timestamp);
    while (_frameTimes.length > 1 &&
        timestamp - _frameTimes.first > const Duration(seconds: 2)) {
      _frameTimes.removeFirst();
    }
    final span = timestamp - _frameTimes.first;
    _fps = span > Duration.zero
        ? (_frameTimes.length - 1) * 1000 / span.inMilliseconds
        : null;
  }

  Future<void> _showResult(ScannedCard card) async {
    _showingResult = true;
    final action = await Navigator.of(context).push(
      MaterialPageRoute<ResultAction>(
        builder: (context) => ResultPage(card: card, source: 'Debug scanner'),
      ),
    );
    _showingResult = false;
    if (!mounted) return;
    if (action == ResultAction.done) {
      Navigator.of(context).pop();
    } else {
      await _reset();
    }
  }

  Future<void> _reset() {
    setState(() {
      _progress = null;
      _step = null;
    });
    return _controller.reset();
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
    } on CardScanError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'The torch is not available')),
      );
    }
  }

  void _setScanOptions(CardScanOptions options) {
    final votesReset = options.changesVotingFrom(_controller.options);
    _controller.options = options;
    if (votesReset) {
      setState(() {
        _progress = _controller.value.progress;
        _step = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.value;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Debug scanner'),
        actions: [
          if (_controller.hasTorch)
            IconButton(
              tooltip: _controller.isTorchOn
                  ? 'Turn torch off'
                  : 'Turn torch on',
              onPressed: state is CardScanScanning ? _toggleTorch : null,
              icon: Icon(
                _controller.isTorchOn
                    ? Icons.flashlight_on_rounded
                    : Icons.flashlight_off_rounded,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: CardScannerView(
              controller: _controller,
              overlayBuilder: (context, state, cardRect) => DebugOverlay(
                controller: _controller,
                state: state,
                cardRect: cardRect,
                options: _debug,
              ),
            ),
          ),
          ScanPanel(
            progress: _progress,
            scanOptions: _controller.options,
            onScanOptionsChanged: _setScanOptions,
            debug: _debug,
            onDebugChanged: (debug) => setState(() => _debug = debug),
            onReset: () => unawaited(_reset()),
            framesPerSecond: _fps,
            recognitionTime: _step?.frame.recognitionTime,
            lineCount: _step?.lines.length,
          ),
        ],
      ),
    );
  }
}
