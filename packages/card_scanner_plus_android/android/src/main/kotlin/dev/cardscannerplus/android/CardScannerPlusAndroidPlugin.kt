package dev.cardscannerplus.android

import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Flutter entry point for the Android implementation of card_scanner_plus.
 *
 * Milestone 0 only registers the plugin so the federated wiring can be built
 * and verified. The channel handlers (see PROTOCOL.md in
 * card_scanner_plus_platform_interface) and the CameraX + ML Kit pipeline
 * land in milestone 5.
 */
class CardScannerPlusAndroidPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit
}
