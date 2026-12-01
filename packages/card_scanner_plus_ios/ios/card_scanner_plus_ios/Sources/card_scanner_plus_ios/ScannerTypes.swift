import CoreGraphics
import Flutter
import Foundation

/// Error codes shared with Dart (`ScannerErrorCode`). See PROTOCOL.md.
enum ScannerErrorCode: String {
  case permissionDenied
  case permissionRestricted
  case cameraUnavailable
  case unsupported
  case notStarted
  case invalidImage
  case recognitionFailed
  case unknown
}

/// A failure reported to Dart as a `PlatformException`.
struct ScannerError: Error {
  let code: ScannerErrorCode
  let message: String

  init(_ code: ScannerErrorCode, _ message: String) {
    self.code = code
    self.message = message
  }

  var flutterError: FlutterError {
    FlutterError(code: code.rawValue, message: message, details: nil)
  }
}

/// A rectangle normalized to 0–1 of the upright image, with a top-left
/// origin. On the wire: `[left, top, width, height]`.
struct NormalizedBox: Equatable {
  var left: Double
  var top: Double
  var width: Double
  var height: Double

  static let full = NormalizedBox(left: 0, top: 0, width: 1, height: 1)

  init(left: Double, top: Double, width: Double, height: Double) {
    self.left = left
    self.top = top
    self.width = width
    self.height = height
  }

  /// Decodes `[left, top, width, height]`; nil for anything else.
  init?(wire: Any?) {
    guard let values = wire as? [Any], values.count == 4 else { return nil }
    let numbers = values.compactMap { ($0 as? NSNumber)?.doubleValue }
    guard numbers.count == 4 else { return nil }
    self.init(left: numbers[0], top: numbers[1], width: numbers[2], height: numbers[3])
  }

  var wire: [Double] { [left, top, width, height] }

  var centerX: Double { left + width / 2 }
  var centerY: Double { top + height / 2 }

  /// This rectangle limited to the unit square. Nil when nothing is left.
  func clampedToUnit() -> NormalizedBox? {
    if left >= 0, top >= 0, left + width <= 1, top + height <= 1 {
      return width > 0.01 && height > 0.01 ? self : nil
    }
    let l = min(max(left, 0), 1)
    let t = min(max(top, 0), 1)
    let r = min(max(left + width, 0), 1)
    let b = min(max(top + height, 0), 1)
    guard r - l > 0.01, b - t > 0.01 else { return nil }
    return NormalizedBox(left: l, top: t, width: r - l, height: b - t)
  }

  /// The same area in Vision's coordinates (bottom-left origin).
  var visionRect: CGRect {
    CGRect(x: left, y: 1 - top - height, width: width, height: height)
  }

  /// Converts a Vision bounding box (bottom-left origin, relative to
  /// `regionOfInterest`, itself in Vision coordinates) to a top-left box
  /// relative to the whole image.
  static func fromVision(_ box: CGRect, regionOfInterest roi: CGRect) -> NormalizedBox {
    let x = roi.origin.x + box.origin.x * roi.width
    let y = roi.origin.y + box.origin.y * roi.height
    let width = box.width * roi.width
    let height = box.height * roi.height
    return NormalizedBox(
      left: Double(x),
      top: Double(1 - y - height),
      width: Double(width),
      height: Double(height))
  }
}

/// The `start` configuration. See PROTOCOL.md.
struct ScannerConfiguration {
  enum Resolution: String {
    case medium
    case high
    case veryHigh
  }

  enum RecognitionMode: String {
    case accurate
    case fast
  }

  var resolution: Resolution = .high
  var regionOfInterest: NormalizedBox?
  var maxFramesPerSecond: Int = 10
  var recognitionMode: RecognitionMode = .accurate

  init() {}

  /// Decodes the wire map, falling back to defaults for missing or unknown
  /// values.
  init(wire: Any?) {
    guard let map = wire as? [String: Any] else { return }
    if let value = map["resolution"] as? String, let resolution = Resolution(rawValue: value) {
      self.resolution = resolution
    }
    regionOfInterest = NormalizedBox(wire: map["regionOfInterest"])?.clampedToUnit()
    if let fps = (map["maxFramesPerSecond"] as? NSNumber)?.intValue {
      maxFramesPerSecond = min(max(fps, 1), 30)
    }
    if let value = map["recognitionMode"] as? String,
      let mode = RecognitionMode(rawValue: value)
    {
      recognitionMode = mode
    }
    // `secureScreen` is Android-only.
  }
}

/// One recognized line, ready for the wire.
struct RecognizedLine {
  let text: String
  let box: NormalizedBox
  let confidence: Float

  var wire: [String: Any] {
    ["text": text, "box": box.wire, "confidence": Double(confidence)]
  }
}

/// Builds the wire map of a frame. See PROTOCOL.md.
func frameWire(
  lines: [RecognizedLine],
  imageWidth: Int,
  imageHeight: Int,
  timestampMs: Int,
  recognitionMs: Int
) -> [String: Any] {
  [
    "lines": lines.map(\.wire),
    "imageWidth": imageWidth,
    "imageHeight": imageHeight,
    "timestampMs": timestampMs,
    "recognitionMs": recognitionMs,
  ]
}
