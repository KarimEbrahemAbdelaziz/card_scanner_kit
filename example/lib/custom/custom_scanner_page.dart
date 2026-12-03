import 'dart:async';

import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings_scope.dart';
import '../result/result_page.dart';
import 'custom_overlay.dart';

/// Integration level 2 with an app-defined overlay: the page owns a
/// [CardScannerController] and draws its own UI over a [CardScannerView].
class CustomScannerPage extends StatefulWidget {
  const CustomScannerPage({super.key});

  @override
  State<CustomScannerPage> createState() => _CustomScannerPageState();
}

class _CustomScannerPageState extends State<CustomScannerPage> {
  late final CardScannerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CardScannerController(
      options: SettingsScope.read(context).toScanOptions(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _useCard(ScannedCard card) async {
    final action = await Navigator.of(context).push(
      MaterialPageRoute<ResultAction>(
        builder: (context) => ResultPage(card: card, source: 'Custom scanner'),
      ),
    );
    if (!mounted) return;
    if (action == ResultAction.scanAgain) {
      await _controller.reset();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: Colors.black,
      body: CardScannerView(
        controller: _controller,
        overlayBuilder: (context, state, cardRect) => CustomOverlay(
          controller: _controller,
          state: state,
          cardRect: cardRect,
          onUseCard: (card) => unawaited(_useCard(card)),
          onClose: () => Navigator.of(context).maybePop(),
        ),
      ),
    ),
  );
}
