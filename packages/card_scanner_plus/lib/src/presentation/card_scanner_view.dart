import 'dart:async';

import 'package:card_scanner_plus_core/card_scanner_plus_core.dart';
import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../application/card_scan_error.dart';
import '../application/card_scan_state.dart';
import '../application/card_scanner_controller.dart';
import 'camera_preview.dart';
import 'card_scanner_overlay.dart';
import 'card_scanner_strings.dart';
import 'card_scanner_theme.dart';
import 'preview_geometry.dart';

/// Builds what a [CardScannerView] shows over the camera image.
///
/// [cardRect] is the card frame in the view's coordinates; [state] is the
/// controller's current state.
typedef CardScannerOverlayBuilder =
    Widget Function(BuildContext context, CardScanState state, Rect cardRect);

/// The camera image of a [CardScannerController], with an overlay: the
/// scanner inside your own screen.
///
/// ```dart
/// class _MyScreenState extends State<MyScreen> {
///   final _controller = CardScannerController();
///
///   @override
///   void dispose() {
///     _controller.dispose();
///     super.dispose();
///   }
///
///   @override
///   Widget build(BuildContext context) =>
///       CardScannerView(controller: _controller);
/// }
/// ```
///
/// The view fills the space it is given and covers it with the camera image,
/// cropping the overflowing sides. It starts the controller when it first
/// appears (see [autoStart]), tells it where the card frame is, and
/// announces each confirmed field to screen readers. When the user comes
/// back from the Settings app after allowing camera access, it starts again.
///
/// The view never stops the controller; dispose the controller for that.
class CardScannerView extends StatefulWidget {
  /// Creates a view of [controller].
  const CardScannerView({
    required this.controller,
    this.overlayBuilder,
    this.theme,
    this.strings = const CardScannerStrings(),
    this.autoStart = true,
    this.announceProgress = true,
    super.key,
  });

  /// The scan to show.
  final CardScannerController controller;

  /// Builds the overlay. Defaults to a [CardScannerOverlay].
  final CardScannerOverlayBuilder? overlayBuilder;

  /// Overrides the app theme's [CardScannerTheme].
  final CardScannerTheme? theme;

  /// The text shown and announced.
  final CardScannerStrings strings;

  /// Whether to start an idle [controller] when the view first appears.
  final bool autoStart;

  /// Whether to announce confirmed fields and the completed scan to screen
  /// readers.
  final bool announceProgress;

  @override
  State<CardScannerView> createState() => _CardScannerViewState();
}

class _CardScannerViewState extends State<CardScannerView> {
  late final AppLifecycleListener _lifecycle;
  Set<CardField> _announced = const {};
  bool _announcedCompletion = false;
  NormalizedBox? _reportedRegion;

  CardScannerController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onAppResumed);
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.autoStart && _controller.value is CardScanIdle) {
        unawaited(_controller.start());
      }
    });
  }

  @override
  void didUpdateWidget(CardScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != _controller) {
      oldWidget.controller.removeListener(_onChanged);
      _controller.addListener(_onChanged);
      _reportedRegion = null;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  /// After the user allowed camera access in Settings, start again. The
  /// controller won't prompt: a permanent denial can't show a prompt.
  void _onAppResumed() {
    if (_controller.value case CardScanFailed(
      error: CardScanPermissionDenied(permanently: true),
    )) {
      unawaited(_controller.start());
    }
  }

  void _onChanged() {
    if (!widget.announceProgress || !mounted) return;
    final state = _controller.value;
    if (state is CardScanCompleted) {
      if (!_announcedCompletion) {
        _announcedCompletion = true;
        _announce(widget.strings.completedAnnouncement);
      }
      return;
    }
    _announcedCompletion = false;
    final locked = state.progress?.lockedFields ?? const <CardField>{};
    for (final field in CardField.values) {
      if (locked.contains(field) && !_announced.contains(field)) {
        _announce(widget.strings.fieldReadAnnouncement(field));
      }
    }
    _announced = locked;
  }

  void _announce(String message) => unawaited(
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ),
  );

  /// Tells the controller which part of the image the card frame covers,
  /// after the frame is laid out.
  void _reportRegion(NormalizedBox region) {
    if (region == _reportedRegion) return;
    _reportedRegion = region;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.setGuideRegion(region);
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = ResolvedCardScannerTheme.of(context, widget.theme);
    return ColoredBox(
      color: style.backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) => ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.value;
            final preview = state.preview;
            final geometry = PreviewGeometry(
              viewport: constraints.biggest,
              // Before the camera starts, assume a portrait 16:9 image.
              aspectRatio: preview?.displayAspectRatio ?? 9 / 16,
            );
            final cardRect = geometry.guide(
              _controller.options.cardOrientation,
            );
            if (preview != null) {
              _reportRegion(geometry.regionOfInterest(cardRect));
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                if (preview != null) ScannerCameraPreview(preview: preview),
                widget.overlayBuilder?.call(context, state, cardRect) ??
                    CardScannerOverlay(
                      controller: _controller,
                      cardRect: cardRect,
                      theme: widget.theme,
                      strings: widget.strings,
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
