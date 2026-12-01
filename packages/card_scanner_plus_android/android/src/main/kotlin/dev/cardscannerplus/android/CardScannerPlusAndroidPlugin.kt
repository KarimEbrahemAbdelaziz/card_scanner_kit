package dev.cardscannerplus.android

import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Flutter entry point for the Android implementation of card_scanner_plus.
 *
 * Milestone 0 only registers the plugin so the federated wiring can be built
 * and verified. The Pigeon host API (milestone 2) and the CameraX + ML Kit
 * pipeline (milestone 5) are attached here later.
 */
class CardScannerPlusAndroidPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit
}
