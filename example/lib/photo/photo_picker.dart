import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Where a photo comes from.
enum PhotoSource { gallery, camera }

/// Picks a photo and returns its bytes, or null when the user cancels.
///
/// An interface so widget tests can supply photos without the system picker.
abstract interface class PhotoPicker {
  Future<Uint8List?> pick(PhotoSource source);
}

/// The system photo picker and camera, through `image_picker`.
final class SystemPhotoPicker implements PhotoPicker {
  const SystemPhotoPicker();

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    final file = await ImagePicker().pickImage(
      source: switch (source) {
        PhotoSource.gallery => ImageSource.gallery,
        PhotoSource.camera => ImageSource.camera,
      },
      // Large enough for card digits, small enough to recognize quickly.
      maxWidth: 3000,
      maxHeight: 3000,
      imageQuality: 92,
    );
    return file?.readAsBytes();
  }
}
