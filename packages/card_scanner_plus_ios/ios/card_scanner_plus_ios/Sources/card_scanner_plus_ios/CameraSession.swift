import AVFoundation
import CoreMedia
import CoreVideo
import Flutter
import Foundation

/// One camera scanning session: the capture pipeline, the Flutter preview
/// texture and rate-limited text recognition.
///
/// Threads:
/// - `sessionQueue` configures, starts and stops the capture session.
/// - `videoQueue` receives camera frames.
/// - `recognitionQueue` runs Vision, one frame at a time.
/// - Events and Flutter calls go through the main thread.
/// Mutable state shared between them is guarded by `lock`.
final class CameraSession: NSObject, FlutterTexture, AVCaptureVideoDataOutputSampleBufferDelegate {
  typealias EventSink = ([String: Any]) -> Void

  private let configuration: ScannerConfiguration
  private let textureRegistry: FlutterTextureRegistry
  private let emit: EventSink

  private let captureSession = AVCaptureSession()
  private let videoOutput = AVCaptureVideoDataOutput()
  private var device: AVCaptureDevice?
  private let sessionQueue = DispatchQueue(label: "dev.cardscannerplus.session")
  private let videoQueue = DispatchQueue(label: "dev.cardscannerplus.video", qos: .userInitiated)
  private let recognitionQueue = DispatchQueue(
    label: "dev.cardscannerplus.recognition", qos: .userInitiated)
  private let recognizer = TextRecognizer()
  private var observers: [NSObjectProtocol] = []

  // Guarded by `lock`.
  private let lock = NSLock()
  private var latestBuffer: CVPixelBuffer?
  private var running = false
  private var paused = false
  private var interrupted = false
  private var deliversFrames = false
  private var recognizing = false
  private var lastRecognitionTime = -Double.infinity
  private var firstFrameTime: Double?
  private var regionOfInterest: NormalizedBox?
  private var textureId: Int64 = 0

  init(
    configuration: ScannerConfiguration,
    textureRegistry: FlutterTextureRegistry,
    deliversFrames: Bool,
    emit: @escaping EventSink
  ) {
    self.configuration = configuration
    self.textureRegistry = textureRegistry
    self.emit = emit
    self.deliversFrames = deliversFrames
    self.regionOfInterest = configuration.regionOfInterest
    super.init()
  }

  var isRunning: Bool { locked { running } }

  // MARK: - Lifecycle

  /// Registers the texture, configures the camera and starts it. Calls back
  /// on the main thread with the preview description.
  func start(completion: @escaping (Result<[String: Any], ScannerError>) -> Void) {
    let id = textureRegistry.register(self)
    locked {
      textureId = id
      running = true
    }
    sessionQueue.async { [weak self] in
      guard let self else { return }
      do {
        let (width, height) = try self.configure()
        self.captureSession.startRunning()
        DispatchQueue.main.async {
          self.observeSession()
          completion(
            .success([
              "textureId": id,
              "width": width,
              "height": height,
              // The video connection already rotates frames to portrait.
              "quarterTurns": 0,
              "hasTorch": self.device?.hasTorch ?? false,
            ]))
        }
      } catch {
        let scannerError =
          (error as? ScannerError) ?? ScannerError(.cameraUnavailable, error.localizedDescription)
        self.teardownCapture()
        DispatchQueue.main.async {
          self.locked { self.running = false }
          self.textureRegistry.unregisterTexture(id)
          completion(.failure(scannerError))
        }
      }
    }
  }

  /// Stops the camera, turns the torch off and releases the texture. Calls
  /// back on the main thread. Safe to call more than once.
  func stop(completion: @escaping () -> Void) {
    let wasRunning = locked { () -> Bool in
      let was = running
      running = false
      return was
    }
    removeObservers()
    guard wasRunning else {
      completion()
      return
    }
    sessionQueue.async { [weak self] in
      guard let self else { return }
      self.teardownCapture()
      DispatchQueue.main.async {
        let id = self.locked { () -> Int64 in
          self.latestBuffer = nil
          return self.textureId
        }
        self.textureRegistry.unregisterTexture(id)
        completion()
      }
    }
  }

  func setDeliversFrames(_ value: Bool) {
    locked { deliversFrames = value }
  }

  func setPaused(_ value: Bool) {
    locked { paused = value }
  }

  func setTorch(enabled: Bool, completion: @escaping (ScannerError?) -> Void) {
    sessionQueue.async { [weak self] in
      let error = self?.applyTorch(enabled: enabled)
      DispatchQueue.main.async { completion(error) }
    }
  }

  func setRegionOfInterest(_ region: NormalizedBox?) {
    let clamped = region?.clampedToUnit()
    locked { regionOfInterest = clamped }
    sessionQueue.async { [weak self] in
      guard let self, let device = self.device else { return }
      do {
        try device.lockForConfiguration()
        Self.applyPointOfInterest(clamped ?? .full, to: device)
        device.unlockForConfiguration()
      } catch {
        // Focus stays where it was.
      }
    }
  }

  // MARK: - FlutterTexture

  func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
    locked {
      guard let buffer = latestBuffer else { return nil }
      return Unmanaged.passRetained(buffer)
    }
  }

  // MARK: - Frames

  func captureOutput(
    _ output: AVCaptureOutput,
    didOutput sampleBuffer: CMSampleBuffer,
    from connection: AVCaptureConnection
  ) {
    guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
    let time = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sampleBuffer))
    let minimumInterval = 1.0 / Double(configuration.maxFramesPerSecond)

    let (id, shouldRecognize, region, timestampMs) = locked {
      () -> (Int64, Bool, NormalizedBox?, Int) in
      latestBuffer = pixelBuffer
      let first = firstFrameTime ?? time
      firstFrameTime = first
      let recognize =
        running && deliversFrames && !paused && !interrupted && !recognizing
        && time - lastRecognitionTime >= minimumInterval
      if recognize {
        recognizing = true
        lastRecognitionTime = time
      }
      return (textureId, recognize, regionOfInterest, Int(((time - first) * 1000).rounded()))
    }

    DispatchQueue.main.async { [weak self] in
      guard let self, self.isRunning else { return }
      self.textureRegistry.textureFrameAvailable(id)
    }

    guard shouldRecognize else { return }
    let width = CVPixelBufferGetWidth(pixelBuffer)
    let height = CVPixelBufferGetHeight(pixelBuffer)
    let mode = effectiveRecognitionMode()
    recognitionQueue.async { [weak self] in
      guard let self else { return }
      let started = DispatchTime.now()
      let lines =
        (try? self.recognizer.recognize(
          pixelBuffer: pixelBuffer, regionOfInterest: region, mode: mode)) ?? []
      let elapsedMs = Int(
        (DispatchTime.now().uptimeNanoseconds - started.uptimeNanoseconds) / 1_000_000)
      let deliver = self.locked { () -> Bool in
        self.recognizing = false
        return self.running && self.deliversFrames && !self.paused && !self.interrupted
      }
      guard deliver else { return }
      // Frames are sent even without lines: Dart uses them for diagnostics.
      self.emit([
        "type": "frame",
        "frame": frameWire(
          lines: lines, imageWidth: width, imageHeight: height,
          timestampMs: timestampMs, recognitionMs: elapsedMs),
      ])
    }
  }

  /// Falls back to the fast level when the device runs hot.
  private func effectiveRecognitionMode() -> ScannerConfiguration.RecognitionMode {
    switch ProcessInfo.processInfo.thermalState {
    case .serious, .critical: return .fast
    default: return configuration.recognitionMode
    }
  }

  // MARK: - Configuration (session queue)

  /// Configures the capture pipeline and returns the upright frame size.
  private func configure() throws -> (Int, Int) {
    guard
      let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    else {
      throw ScannerError(.cameraUnavailable, "This device has no back camera")
    }
    self.device = device

    captureSession.beginConfiguration()
    defer { captureSession.commitConfiguration() }

    let input: AVCaptureDeviceInput
    do {
      input = try AVCaptureDeviceInput(device: device)
    } catch {
      throw ScannerError(.cameraUnavailable, error.localizedDescription)
    }
    guard captureSession.canAddInput(input) else {
      throw ScannerError(.cameraUnavailable, "The camera can't be used right now")
    }
    captureSession.addInput(input)

    let preset = Self.preset(for: configuration.resolution)
    captureSession.sessionPreset = captureSession.canSetSessionPreset(preset) ? preset : .high

    videoOutput.videoSettings = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
    ]
    videoOutput.alwaysDiscardsLateVideoFrames = true
    videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
    guard captureSession.canAddOutput(videoOutput) else {
      throw ScannerError(.cameraUnavailable, "The camera output can't be added")
    }
    captureSession.addOutput(videoOutput)

    if let connection = videoOutput.connection(with: .video) {
      Self.rotateToPortrait(connection)
    }

    do {
      try device.lockForConfiguration()
      if device.isFocusModeSupported(.continuousAutoFocus) {
        device.focusMode = .continuousAutoFocus
      }
      if device.isAutoFocusRangeRestrictionSupported {
        device.autoFocusRangeRestriction = .near
      }
      if device.isExposureModeSupported(.continuousAutoExposure) {
        device.exposureMode = .continuousAutoExposure
      }
      Self.applyPointOfInterest(regionOfInterest ?? .full, to: device)
      device.videoZoomFactor = Self.recommendedZoomFactor(for: device)
      device.unlockForConfiguration()
    } catch {
      // Defaults still work; focus may be slower.
    }

    let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
    let long = Int(max(dimensions.width, dimensions.height))
    let short = Int(min(dimensions.width, dimensions.height))
    return (short, long)
  }

  private func teardownCapture() {
    if let device, device.hasTorch, device.torchMode != .off {
      if (try? device.lockForConfiguration()) != nil {
        device.torchMode = .off
        device.unlockForConfiguration()
      }
    }
    if captureSession.isRunning {
      captureSession.stopRunning()
    }
    captureSession.beginConfiguration()
    captureSession.inputs.forEach(captureSession.removeInput)
    captureSession.outputs.forEach(captureSession.removeOutput)
    captureSession.commitConfiguration()
    videoOutput.setSampleBufferDelegate(nil, queue: nil)
  }

  private func applyTorch(enabled: Bool) -> ScannerError? {
    guard isRunning, let device else {
      return ScannerError(.notStarted, "No scanning session is running")
    }
    guard device.hasTorch, device.isTorchModeSupported(enabled ? .on : .off) else {
      return enabled ? ScannerError(.unsupported, "This camera has no torch") : nil
    }
    do {
      try device.lockForConfiguration()
      device.torchMode = enabled ? .on : .off
      device.unlockForConfiguration()
      return nil
    } catch {
      return ScannerError(.cameraUnavailable, error.localizedDescription)
    }
  }

  static func preset(for resolution: ScannerConfiguration.Resolution) -> AVCaptureSession.Preset {
    switch resolution {
    case .medium: return .hd1280x720
    case .high: return .hd1920x1080
    case .veryHigh: return .hd4K3840x2160
    }
  }

  private static func rotateToPortrait(_ connection: AVCaptureConnection) {
    if #available(iOS 17.0, *) {
      if connection.isVideoRotationAngleSupported(90) {
        connection.videoRotationAngle = 90
      }
    } else if connection.isVideoOrientationSupported {
      connection.videoOrientation = .portrait
    }
  }

  /// Focus and exposure follow the centre of the region of interest.
  /// `region` is in upright portrait coordinates; the device expects the
  /// sensor's landscape coordinates.
  private static func applyPointOfInterest(_ region: NormalizedBox, to device: AVCaptureDevice) {
    let point = devicePoint(forPortraitX: region.centerX, y: region.centerY)
    if device.isFocusPointOfInterestSupported {
      device.focusPointOfInterest = point
    }
    if device.isExposurePointOfInterestSupported {
      device.exposurePointOfInterest = point
    }
  }

  static func devicePoint(forPortraitX x: Double, y: Double) -> CGPoint {
    CGPoint(x: y, y: 1 - x)
  }

  /// Zooms in just enough that a card filling most of the preview is at or
  /// beyond the lens's minimum focus distance. Newer iPhones can't focus on
  /// a card held close, so without this the digits stay blurry.
  static func recommendedZoomFactor(for device: AVCaptureDevice) -> CGFloat {
    let minimumFocusDistance = Float(device.minimumFocusDistance)  // mm, -1 if unknown
    guard minimumFocusDistance > 0 else { return 1 }
    let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
    let aspect = Float(min(dimensions.width, dimensions.height)) / Float(max(dimensions.width, dimensions.height))
    let longSideFov = device.activeFormat.videoFieldOfView * .pi / 180
    let shortSideFov = 2 * atan(tan(longSideFov / 2) * aspect)
    let cardWidth: Float = 85.6  // mm, ISO/IEC 7810 ID-1
    let previewFill: Float = 0.8
    let distance = (cardWidth / previewFill) / (2 * tan(shortSideFov / 2))
    guard distance < minimumFocusDistance else { return 1 }
    let zoom = CGFloat(minimumFocusDistance / distance)
    return min(zoom, device.activeFormat.videoMaxZoomFactor, 3)
  }

  // MARK: - Interruptions (main thread)

  private func observeSession() {
    let center = NotificationCenter.default
    observers = [
      center.addObserver(
        forName: AVCaptureSession.wasInterruptedNotification, object: captureSession, queue: .main
      ) { [weak self] notification in
        guard let self else { return }
        let raw = (notification.userInfo?[AVCaptureSessionInterruptionReasonKey] as? NSNumber)?.intValue
        let reason = raw.flatMap(AVCaptureSession.InterruptionReason.init(rawValue:))
        self.locked { self.interrupted = true }
        self.emit(["type": "interrupted", "reason": Self.wireName(for: reason)])
      },
      center.addObserver(
        forName: AVCaptureSession.interruptionEndedNotification, object: captureSession, queue: .main
      ) { [weak self] _ in
        guard let self else { return }
        self.locked { self.interrupted = false }
        self.emit(["type": "resumed"])
      },
      center.addObserver(
        forName: AVCaptureSession.runtimeErrorNotification, object: captureSession, queue: .main
      ) { [weak self] notification in
        guard let self else { return }
        let error = notification.userInfo?[AVCaptureSessionErrorKey] as? AVError
        if error?.code == .mediaServicesWereReset {
          // Recoverable: restart the same session.
          self.sessionQueue.async {
            if self.isRunning { self.captureSession.startRunning() }
          }
          return
        }
        self.emit([
          "type": "error",
          "code": ScannerErrorCode.cameraUnavailable.rawValue,
          "message": error?.localizedDescription ?? "The camera stopped unexpectedly",
        ])
        self.stop {}
      },
    ]
  }

  private func removeObservers() {
    observers.forEach(NotificationCenter.default.removeObserver)
    observers = []
  }

  static func wireName(for reason: AVCaptureSession.InterruptionReason?) -> String {
    switch reason {
    case .videoDeviceNotAvailableInBackground: return "background"
    case .videoDeviceInUseByAnotherClient, .videoDeviceNotAvailableWithMultipleForegroundApps:
      return "cameraInUse"
    case .videoDeviceNotAvailableDueToSystemPressure: return "systemPressure"
    default: return "unknown"
    }
  }

  // MARK: - Locking

  private func locked<T>(_ body: () -> T) -> T {
    lock.lock()
    defer { lock.unlock() }
    return body()
  }
}
