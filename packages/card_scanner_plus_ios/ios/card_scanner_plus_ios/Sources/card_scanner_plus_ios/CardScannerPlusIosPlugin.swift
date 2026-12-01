import Flutter
import UIKit

/// Flutter entry point for the iOS implementation of card_scanner_plus.
///
/// Milestone 0 only registers the plugin so the federated wiring can be built
/// and verified. The Pigeon host API (milestone 2) and the AVFoundation +
/// Vision pipeline (milestone 3) are attached here later.
public final class CardScannerPlusIosPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Intentionally empty until the host API exists.
  }
}
