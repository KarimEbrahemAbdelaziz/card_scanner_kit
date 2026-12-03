import 'package:card_scanner_kit/card_scanner_kit.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings_scope.dart';
import '../result/labels.dart';
import '../result/result_page.dart';
import 'photo_picker.dart';
import 'sample_card.dart';
import 'sample_card_painter.dart';
import 'sample_card_tile.dart';

/// Integration level 3: reads a card from a photo with
/// `CardScanner.scanImage`. Photos come from the gallery, the camera app, or
/// the built-in sample cards (handy on simulators and emulators).
class PhotoScanPage extends StatefulWidget {
  const PhotoScanPage({
    this.picker = const SystemPhotoPicker(),
    this.renderSample = SampleCardPainter.render,
    super.key,
  });

  final PhotoPicker picker;

  /// Turns a sample card into photo bytes.
  final Future<Uint8List> Function(SampleCard card) renderSample;

  @override
  State<PhotoScanPage> createState() => _PhotoScanPageState();
}

class _PhotoScanPageState extends State<PhotoScanPage> {
  Uint8List? _photo;
  bool _busy = false;
  String? _error;

  Future<void> _scan(Future<Uint8List?> Function() load, String source) async {
    final options = SettingsScope.read(context).toScanOptions();
    setState(() {
      _busy = true;
      _error = null;
      _photo = null;
    });
    final Uint8List? bytes;
    try {
      bytes = await load();
    } on PlatformException catch (error) {
      _finish(error: error.message ?? 'The photo could not be opened.');
      return;
    }
    if (bytes == null) {
      _finish(); // Cancelled.
      return;
    }
    if (!mounted) return;
    setState(() => _photo = bytes);
    final outcome = await CardScanner.scanImage(bytes, options: options);
    if (!mounted) return;
    switch (outcome) {
      case CardScanSuccess(:final card):
        _finish();
        final action = await Navigator.of(context).push(
          MaterialPageRoute<ResultAction>(
            builder: (context) => ResultPage(card: card, source: source),
          ),
        );
        if (action == ResultAction.done && mounted) {
          Navigator.of(context).pop();
        }
      case CardScanFailure(:final error):
        _finish(error: error.label, keepPhoto: true);
      case CardScanCancelled():
        _finish();
    }
  }

  void _finish({String? error, bool keepPhoto = false}) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (!keepPhoto) _photo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final photo = _photo;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan a photo')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              'Reads the card in a photo on this device. Nothing is uploaded '
              'or kept.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _scan(
                            () => widget.picker.pick(PhotoSource.gallery),
                            'Photo',
                          ),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Choose photo'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _scan(
                            () => widget.picker.pick(PhotoSource.camera),
                            'Photo',
                          ),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: const Text('Take photo'),
                  ),
                ),
              ],
            ),
            if (photo != null || _busy) ...[
              const SizedBox(height: 20),
              Card(
                child: Column(
                  children: [
                    if (photo != null)
                      AspectRatio(
                        aspectRatio: PreviewGeometry.cardAspectRatio,
                        child: Image.memory(
                          photo,
                          fit: BoxFit.cover,
                          semanticLabel: 'The photo being read',
                        ),
                      ),
                    if (_busy)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Reading the card…',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 16),
              Card(
                color: colors.errorContainer,
                child: ListTile(
                  leading: Icon(
                    Icons.error_outline_rounded,
                    color: colors.onErrorContainer,
                  ),
                  title: Text(
                    error,
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Text('Sample cards', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Made-up cards in every number layout, for simulators and '
              'emulators.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.05,
              children: [
                for (final sample in SampleCard.all)
                  SampleCardTile(
                    card: sample,
                    onTap: _busy
                        ? null
                        : () => _scan(
                            () => widget.renderSample(sample),
                            'Sample card',
                          ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
