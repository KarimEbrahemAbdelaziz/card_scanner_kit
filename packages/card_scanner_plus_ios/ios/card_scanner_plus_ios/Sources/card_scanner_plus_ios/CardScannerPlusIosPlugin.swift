import Flutter
import UIKit

/// Flutter entry point for the iOS implementation of card_scanner_plus.
///
/// Serves the method and event channels described in PROTOCOL.md (in
/// card_scanner_plus_platform_interface). The camera runs in
/// `CameraSession`; text recognition in `TextRecognizer`. Card parsing
/// happens in Dart.
public final class CardScannerPlusIosPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  static let methodChannelName = "dev.cardscannerplus/scanner"
  static let eventChannelName = "dev.cardscannerplus/scanner/events"

  private let textures: FlutterTextureRegistry
  private var session: CameraSession?
  private var eventSink: FlutterEventSink?
  private let imageQueue = DispatchQueue(label: "dev.cardscannerplus.image", qos: .userInitiated)

  init(textures: FlutterTextureRegistry) {
    self.textures = textures
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = CardScannerPlusIosPlugin(textures: registrar.textures())
    let methods = FlutterMethodChannel(
      name: methodChannelName, binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: methods)
    let events = FlutterEventChannel(name: eventChannelName, binaryMessenger: registrar.messenger())
    events.setStreamHandler(instance)
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    session?.stop {}
    session = nil
    eventSink = nil
  }

  // MARK: - Method channel (main thread)

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "checkPermission":
      result(CameraPermission.current())

    case "requestPermission":
      CameraPermission.request { status in result(status) }

    case "openAppSettings":
      guard let url = URL(string: UIApplication.openSettingsURLString) else {
        result(false)
        return
      }
      UIApplication.shared.open(url) { opened in result(opened) }

    case "start":
      start(configuration: ScannerConfiguration(wire: call.arguments), result: result)

    case "stop":
      let current = session
      session = nil
      guard let current else {
        result(nil)
        return
      }
      current.stop { result(nil) }

    case "setPaused":
      guard let session = runningSession(result) else { return }
      session.setPaused(arguments?["paused"] as? Bool ?? false)
      result(nil)

    case "setTorch":
      guard let session = runningSession(result) else { return }
      session.setTorch(enabled: arguments?["enabled"] as? Bool ?? false) { error in
        result(error?.flutterError)
      }

    case "setRegionOfInterest":
      guard let session = runningSession(result) else { return }
      session.setRegionOfInterest(NormalizedBox(wire: arguments?["region"]))
      result(nil)

    case "recognizeImage":
      guard let bytes = arguments?["bytes"] as? FlutterStandardTypedData else {
        result(ScannerError(.invalidImage, "No image bytes were sent").flutterError)
        return
      }
      imageQueue.async {
        let outcome = StillImageRecognizer.recognize(data: bytes.data)
        DispatchQueue.main.async {
          switch outcome {
          case .success(let frame): result(frame)
          case .failure(let error): result(error.flutterError)
          }
        }
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func start(configuration: ScannerConfiguration, result: @escaping FlutterResult) {
    if let error = CameraPermission.startError() {
      result(error.flutterError)
      return
    }
    let begin = { [weak self] in
      guard let self else { return }
      let session = CameraSession(
        configuration: configuration,
        textureRegistry: self.textures,
        deliversFrames: self.eventSink != nil,
        emit: { [weak self] event in
          DispatchQueue.main.async { self?.eventSink?(event) }
        })
      self.session = session
      session.start { outcome in
        switch outcome {
        case .success(let preview):
          result(preview)
        case .failure(let error):
          if self.session === session { self.session = nil }
          result(error.flutterError)
        }
      }
    }
    // Starting a running session restarts it with the new configuration.
    if let previous = session {
      session = nil
      previous.stop(completion: begin)
    } else {
      begin()
    }
  }

  private func runningSession(_ result: FlutterResult) -> CameraSession? {
    guard let session, session.isRunning else {
      result(ScannerError(.notStarted, "No scanning session is running").flutterError)
      return nil
    }
    return session
  }

  // MARK: - Event channel (main thread)

  public func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    session?.setDeliversFrames(true)
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    session?.setDeliversFrames(false)
    return nil
  }
}
