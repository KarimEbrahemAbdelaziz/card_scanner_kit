import 'package:card_scanner_plus_platform_interface/card_scanner_plus_platform_interface.dart';
import 'package:flutter/material.dart';

import 'scan_message_view.dart';

/// Explains a missing camera permission and offers the right next step.
class PermissionMessage extends StatelessWidget {
  const PermissionMessage({
    required this.status,
    required this.onRetry,
    required this.onOpenSettings,
    super.key,
  });

  final ScannerPermissionStatus? status;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ScannerPermissionStatus.restricted => const ScanMessageView(
        icon: Icons.block_rounded,
        title: 'Camera restricted',
        message: 'A device policy blocks the camera on this device.',
      ),
      ScannerPermissionStatus.permanentlyDenied => ScanMessageView(
        icon: Icons.no_photography_rounded,
        title: 'Camera access is off',
        message: 'Allow camera access in Settings to scan cards.',
        actionLabel: 'Open Settings',
        onAction: onOpenSettings,
      ),
      _ => ScanMessageView(
        icon: Icons.photo_camera_rounded,
        title: 'Camera access needed',
        message:
            'The camera reads your card on this device. Nothing is uploaded.',
        actionLabel: 'Allow camera',
        onAction: onRetry,
      ),
    };
  }
}
