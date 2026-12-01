import CoreVideo
import Foundation
import ImageIO
import Vision

/// Runs Vision text recognition and reports lines in the protocol's
/// coordinates: normalized to the whole upright image, top-left origin.
///
/// Not thread-safe: use one instance per serial queue.
final class TextRecognizer {
  /// Recognizes text in a camera frame that is already upright.
  func recognize(
    pixelBuffer: CVPixelBuffer,
    regionOfInterest: NormalizedBox?,
    mode: ScannerConfiguration.RecognitionMode
  ) throws -> [RecognizedLine] {
    let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
    return try recognize(handler: handler, regionOfInterest: regionOfInterest, mode: mode)
  }

  /// Recognizes text with any image request handler. Vision applies the
  /// handler's orientation, so boxes refer to the upright image.
  func recognize(
    handler: VNImageRequestHandler,
    regionOfInterest: NormalizedBox?,
    mode: ScannerConfiguration.RecognitionMode
  ) throws -> [RecognizedLine] {
    let request = Self.makeRequest(mode: mode)
    let roi = regionOfInterest?.visionRect ?? CGRect(x: 0, y: 0, width: 1, height: 1)
    request.regionOfInterest = roi
    try handler.perform([request])
    let observations = request.results ?? []
    return observations.compactMap { observation in
      guard let candidate = observation.topCandidates(1).first else { return nil }
      let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !text.isEmpty else { return nil }
      return RecognizedLine(
        text: text,
        box: NormalizedBox.fromVision(observation.boundingBox, regionOfInterest: roi),
        confidence: candidate.confidence)
    }
  }

  static func makeRequest(mode: ScannerConfiguration.RecognitionMode) -> VNRecognizeTextRequest {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = mode == .fast ? .fast : .accurate
    // Language correction "fixes" digit runs into words. Card text is
    // mostly digits and names, so it stays off.
    request.usesLanguageCorrection = false
    request.recognitionLanguages = ["en-US"]
    if #available(iOS 16.0, *) {
      request.revision = VNRecognizeTextRequestRevision3
    } else {
      request.revision = VNRecognizeTextRequestRevision2
    }
    return request
  }
}

/// Recognizes text in a still image (JPEG, PNG, HEIC, …).
enum StillImageRecognizer {
  static func recognize(data: Data) -> Result<[String: Any], ScannerError> {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      return .failure(ScannerError(.invalidImage, "The image could not be decoded"))
    }
    let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    let rawOrientation = (properties?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1
    let orientation = CGImagePropertyOrientation(rawValue: rawOrientation) ?? .up

    let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    let started = DispatchTime.now()
    do {
      let lines = try TextRecognizer().recognize(
        handler: handler, regionOfInterest: nil, mode: .accurate)
      let elapsed = Int((DispatchTime.now().uptimeNanoseconds - started.uptimeNanoseconds) / 1_000_000)
      let (width, height) = uprightSize(width: image.width, height: image.height, orientation: orientation)
      return .success(
        frameWire(
          lines: lines, imageWidth: width, imageHeight: height,
          timestampMs: 0, recognitionMs: elapsed))
    } catch {
      return .failure(ScannerError(.recognitionFailed, error.localizedDescription))
    }
  }

  /// The pixel size after applying an EXIF orientation.
  static func uprightSize(width: Int, height: Int, orientation: CGImagePropertyOrientation) -> (Int, Int) {
    switch orientation {
    case .left, .leftMirrored, .right, .rightMirrored:
      return (height, width)
    default:
      return (width, height)
    }
  }
}
