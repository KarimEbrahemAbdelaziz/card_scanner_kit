import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../application/card_scan_error.dart';
import '../application/card_scan_options.dart';
import '../application/card_scan_outcome.dart';
import '../application/card_scan_state.dart';
import '../application/card_scanner_controller.dart';
import 'card_scanner_strings.dart';
import 'card_scanner_theme.dart';
import 'card_scanner_view.dart';
import 'widgets/scanner_top_bar.dart';

/// The ready-made full-screen scanner that `CardScanner.scan` opens.
///
/// It pops itself with a [CardScanOutcome]:
///
/// - [CardScanSuccess] once a card is read.
/// - [CardScanCancelled] when the user closes it, or goes back, while
///   scanning.
/// - [CardScanFailure] when the user closes it while it shows a failure
///   (such as missing camera permission), or right away on a timeout.
///
/// Push it yourself to use your own route or router:
///
/// ```dart
/// final outcome = await Navigator.of(context).push(CardScannerPage.route());
/// ```
class CardScannerPage extends StatefulWidget {
  /// Creates the page.
  const CardScannerPage({
    this.options = CardScanOptions.standard,
    this.theme,
    this.strings = const CardScannerStrings(),
    super.key,
  });

  /// A full-screen dialog route showing the page.
  static Route<CardScanOutcome> route({
    CardScanOptions options = CardScanOptions.standard,
    CardScannerTheme? theme,
    CardScannerStrings strings = const CardScannerStrings(),
  }) => MaterialPageRoute<CardScanOutcome>(
    fullscreenDialog: true,
    settings: const RouteSettings(name: 'card_scanner'),
    builder: (context) =>
        CardScannerPage(options: options, theme: theme, strings: strings),
  );

  /// How the scan behaves.
  final CardScanOptions options;

  /// Overrides the app theme's [CardScannerTheme].
  final CardScannerTheme? theme;

  /// The text shown and announced.
  final CardScannerStrings strings;

  /// How long the confirmed card frame stays on screen before the page
  /// closes with the card.
  static const successDelay = Duration(milliseconds: 400);

  @override
  State<CardScannerPage> createState() => _CardScannerPageState();
}

class _CardScannerPageState extends State<CardScannerPage> {
  late final CardScannerController _controller = CardScannerController(
    options: widget.options,
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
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
    switch (_controller.value) {
      case CardScanCompleted(:final card):
        unawaited(
          _finish(CardScanSuccess(card), after: CardScannerPage.successDelay),
        );
      case CardScanFailed(:final error) when error is CardScanTimeout:
        unawaited(_finish(CardScanFailure(error)));
      case _:
        break;
    }
  }

  void _close() => unawaited(
    _finish(switch (_controller.value) {
      CardScanFailed(:final error) => CardScanFailure(error),
      _ => const CardScanCancelled(),
    }),
  );

  Future<void> _finish(
    CardScanOutcome outcome, {
    Duration after = Duration.zero,
  }) async {
    if (_closing) return;
    _closing = true;
    if (after > Duration.zero) await Future<void>.delayed(after);
    if (mounted) Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final style = ResolvedCardScannerTheme.of(context, widget.theme);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope<CardScanOutcome>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Scaffold(
          backgroundColor: style.backgroundColor,
          body: Stack(
            fit: StackFit.expand,
            children: [
              CardScannerView(
                controller: _controller,
                theme: widget.theme,
                strings: widget.strings,
              ),
              ScannerTopBar(
                controller: _controller,
                theme: style,
                strings: widget.strings,
                onClose: _close,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
