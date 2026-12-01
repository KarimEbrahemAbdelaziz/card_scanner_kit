import Flutter
import UIKit

/// Flutter entry point for the iOS implementation of card_scanner_plus.
///
/// Milestone 0 only registers the plugin so the federated wiring can be built
/// and verified. The channel handlers (see PROTOCOL.md in
/// card_scanner_plus_platform_interface) and the AVFoundation + Vision
/// pipeline land in milestone 3.
public final class CardScannerPlusIosPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Intentionally empty until the host API exists.
  }
}
