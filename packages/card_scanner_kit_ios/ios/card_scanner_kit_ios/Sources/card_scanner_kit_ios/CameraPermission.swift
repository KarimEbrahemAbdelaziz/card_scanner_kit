import AVFoundation

/// Camera permission in the protocol's terms. See PROTOCOL.md.
enum CameraPermission {
  static func current() -> String {
    wireName(for: AVCaptureDevice.authorizationStatus(for: .video))
  }

  /// iOS never shows the prompt twice, so `.denied` maps to
  /// `permanentlyDenied`: only Settings can grant access afterwards.
  static func wireName(for status: AVAuthorizationStatus) -> String {
    switch status {
    case .notDetermined: return "notDetermined"
    case .authorized: return "granted"
    case .denied: return "permanentlyDenied"
    case .restricted: return "restricted"
    @unknown default: return "denied"
    }
  }

  /// Prompts if the user hasn't been asked yet; calls back on the main
  /// thread with the resulting status.
  static func request(completion: @escaping (String) -> Void) {
    guard AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined else {
      completion(current())
      return
    }
    AVCaptureDevice.requestAccess(for: .video) { _ in
      DispatchQueue.main.async { completion(current()) }
    }
  }

  /// The error `start` reports without access, or nil with access.
  static func startError() -> ScannerError? {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: return nil
    case .restricted:
      return ScannerError(.permissionRestricted, "Camera access is restricted on this device")
    default:
      return ScannerError(.permissionDenied, "Camera access has not been granted")
    }
  }
}
