import 'package:material_ui/material_ui.dart';

import '../../application/card_scan_error.dart';
import '../../application/card_scanner_controller.dart';
import '../card_scanner_strings.dart';

/// What the default UI says about a [CardScanError], and the action it
/// offers.
@immutable
final class FailureContent {
  const FailureContent._({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.action,
  });

  /// The content for [error]. Actions run on [controller].
  factory FailureContent.of(
    CardScanError error,
    CardScannerStrings strings,
    CardScannerController controller,
  ) => switch (error) {
    CardScanPermissionDenied(permanently: false) => FailureContent._(
      icon: Icons.photo_camera_rounded,
      title: strings.permissionTitle,
      message: strings.permissionMessage,
      actionLabel: strings.permissionAction,
      action: controller.start,
    ),
    CardScanPermissionDenied(permanently: true) => FailureContent._(
      icon: Icons.no_photography_rounded,
      title: strings.permissionDeniedTitle,
      message: strings.permissionDeniedMessage,
      actionLabel: strings.openSettings,
      action: controller.openAppSettings,
    ),
    CardScanPermissionRestricted() => FailureContent._(
      icon: Icons.block_rounded,
      title: strings.restrictedTitle,
      message: strings.restrictedMessage,
    ),
    CardScanCameraUnavailable() => FailureContent._(
      icon: Icons.videocam_off_rounded,
      title: strings.cameraUnavailableTitle,
      message: strings.cameraUnavailableMessage,
      actionLabel: strings.tryAgain,
      action: controller.start,
    ),
    CardScanUnsupported() => FailureContent._(
      icon: Icons.phonelink_erase_rounded,
      title: strings.unsupportedTitle,
      message: strings.unsupportedMessage,
    ),
    CardScanTimeout() => FailureContent._(
      icon: Icons.timer_off_rounded,
      title: strings.timeoutTitle,
      message: strings.timeoutMessage,
      actionLabel: strings.tryAgain,
      action: controller.reset,
    ),
    CardScanCardExpired() => FailureContent._(
      icon: Icons.event_busy_rounded,
      title: strings.expiredTitle,
      message: strings.expiredMessage,
      actionLabel: strings.scanAnother,
      action: controller.reset,
    ),
    CardScanNotFound() || CardScanInvalidImage() => FailureContent._(
      icon: Icons.image_not_supported_rounded,
      title: strings.notFoundTitle,
      message: strings.notFoundMessage,
    ),
    CardScanUnknownError() => FailureContent._(
      icon: Icons.error_outline_rounded,
      title: strings.errorTitle,
      message: strings.errorMessage,
      actionLabel: strings.tryAgain,
      action: controller.start,
    ),
  };

  /// Illustrates the problem.
  final IconData icon;

  /// What happened.
  final String title;

  /// What to do about it.
  final String message;

  /// The action's label, or null without an action.
  final String? actionLabel;

  /// The action.
  final Future<Object?> Function()? action;
}
