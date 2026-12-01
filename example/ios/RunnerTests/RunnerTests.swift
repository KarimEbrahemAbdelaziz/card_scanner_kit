import AVFoundation
import Flutter
import ImageIO
import UIKit
import UniformTypeIdentifiers
import Vision
import XCTest

@testable import card_scanner_plus_ios

/// Native tests for card_scanner_plus_ios. Run with:
///
///     xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner \
///       -destination 'platform=iOS Simulator,name=iPhone 16 Pro' -only-testing:RunnerTests
final class RunnerTests: XCTestCase {

  // MARK: - Wire types

  func testNormalizedBoxDecodesWireLists() {
    let rect = NormalizedBox(wire: [0.1, 0.2, NSNumber(value: 1), 0.25])
    XCTAssertEqual(rect, NormalizedBox(left: 0.1, top: 0.2, width: 1, height: 0.25))
    XCTAssertNil(NormalizedBox(wire: [0.1, 0.2, 0.3]))
    XCTAssertNil(NormalizedBox(wire: ["a", 0.2, 0.3, 0.4]))
    XCTAssertNil(NormalizedBox(wire: nil))
  }

  func testNormalizedBoxClampsToTheUnitSquare() {
    let clamped = NormalizedBox(left: -0.1, top: 0.5, width: 0.5, height: 0.8).clampedToUnit()
    XCTAssertEqual(clamped, NormalizedBox(left: 0, top: 0.5, width: 0.4, height: 0.5))
    XCTAssertNil(NormalizedBox(left: 1.2, top: 0, width: 0.5, height: 0.5).clampedToUnit())
  }

  func testVisionBoxesBecomeTopLeftWholeImageBoxes() {
    // Without a region of interest: flip the y axis.
    let whole = NormalizedBox.fromVision(
      CGRect(x: 0.1, y: 0.7, width: 0.5, height: 0.1),
      regionOfInterest: CGRect(x: 0, y: 0, width: 1, height: 1))
    assertClose(whole, NormalizedBox(left: 0.1, top: 0.2, width: 0.5, height: 0.1))

    // With one: scale into the region, then flip.
    let roi = NormalizedBox(left: 0.2, top: 0.1, width: 0.5, height: 0.4)
    let inRoi = NormalizedBox.fromVision(
      CGRect(x: 0, y: 0.5, width: 1, height: 0.5), regionOfInterest: roi.visionRect)
    assertClose(inRoi, NormalizedBox(left: 0.2, top: 0.1, width: 0.5, height: 0.2))
  }

  func testConfigurationDecodesTheWireMap() {
    let defaults = ScannerConfiguration(wire: nil)
    XCTAssertEqual(defaults.resolution, .high)
    XCTAssertEqual(defaults.maxFramesPerSecond, 10)
    XCTAssertEqual(defaults.recognitionMode, .accurate)
    XCTAssertNil(defaults.regionOfInterest)

    let config = ScannerConfiguration(wire: [
      "resolution": "veryHigh",
      "regionOfInterest": [0.05, 0.3, 0.9, 0.4],
      "maxFramesPerSecond": 99,
      "recognitionMode": "fast",
      "secureScreen": true,
    ])
    XCTAssertEqual(config.resolution, .veryHigh)
    XCTAssertEqual(
      config.regionOfInterest, NormalizedBox(left: 0.05, top: 0.3, width: 0.9, height: 0.4))
    XCTAssertEqual(config.maxFramesPerSecond, 30, "clamped")
    XCTAssertEqual(config.recognitionMode, .fast)

    let unknown = ScannerConfiguration(wire: ["resolution": "8k", "recognitionMode": "magic"])
    XCTAssertEqual(unknown.resolution, .high)
    XCTAssertEqual(unknown.recognitionMode, .accurate)
  }

  func testPermissionNames() {
    XCTAssertEqual(CameraPermission.wireName(for: .notDetermined), "notDetermined")
    XCTAssertEqual(CameraPermission.wireName(for: .authorized), "granted")
    XCTAssertEqual(CameraPermission.wireName(for: .denied), "permanentlyDenied")
    XCTAssertEqual(CameraPermission.wireName(for: .restricted), "restricted")
  }

  func testInterruptionReasonNames() {
    XCTAssertEqual(CameraSession.wireName(for: .videoDeviceNotAvailableInBackground), "background")
    XCTAssertEqual(CameraSession.wireName(for: .videoDeviceInUseByAnotherClient), "cameraInUse")
    XCTAssertEqual(
      CameraSession.wireName(for: .videoDeviceNotAvailableDueToSystemPressure), "systemPressure")
    XCTAssertEqual(CameraSession.wireName(for: nil), "unknown")
  }

  func testPortraitPointsMapToSensorPoints() {
    XCTAssertEqual(CameraSession.devicePoint(forPortraitX: 0.5, y: 0.5), CGPoint(x: 0.5, y: 0.5))
    // The top-left of the portrait image is the sensor's bottom-left corner.
    XCTAssertEqual(CameraSession.devicePoint(forPortraitX: 0, y: 0), CGPoint(x: 0, y: 1))
    XCTAssertEqual(CameraSession.devicePoint(forPortraitX: 1, y: 0), CGPoint(x: 0, y: 0))
  }

  func testUprightSizeSwapsForQuarterTurns() {
    XCTAssertTrue(
      StillImageRecognizer.uprightSize(width: 40, height: 30, orientation: .up) == (40, 30))
    XCTAssertTrue(
      StillImageRecognizer.uprightSize(width: 40, height: 30, orientation: .right) == (30, 40))
    XCTAssertTrue(
      StillImageRecognizer.uprightSize(width: 40, height: 30, orientation: .leftMirrored) == (30, 40))
  }

  func testPresetsFollowTheRequestedResolution() {
    XCTAssertEqual(CameraSession.preset(for: .medium), .hd1280x720)
    XCTAssertEqual(CameraSession.preset(for: .high), .hd1920x1080)
    XCTAssertEqual(CameraSession.preset(for: .veryHigh), .hd4K3840x2160)
  }

  // MARK: - Method channel

  func testSessionCallsNeedARunningSession() {
    let plugin = CardScannerPlusIosPlugin(textures: StubTextureRegistry())
    for call in [
      FlutterMethodCall(methodName: "setPaused", arguments: ["paused": true]),
      FlutterMethodCall(methodName: "setTorch", arguments: ["enabled": true]),
      FlutterMethodCall(methodName: "setRegionOfInterest", arguments: ["region": NSNull()]),
    ] {
      let reply = invoke(plugin, call)
      XCTAssertEqual((reply as? FlutterError)?.code, "notStarted", call.method)
    }
  }

  func testStopWithoutASessionSucceeds() {
    let plugin = CardScannerPlusIosPlugin(textures: StubTextureRegistry())
    XCTAssertNil(invoke(plugin, FlutterMethodCall(methodName: "stop", arguments: nil)))
  }

  func testUnknownMethodsAreNotImplemented() {
    let plugin = CardScannerPlusIosPlugin(textures: StubTextureRegistry())
    let reply = invoke(plugin, FlutterMethodCall(methodName: "zoom", arguments: nil))
    XCTAssertTrue((reply as AnyObject) === (FlutterMethodNotImplemented as AnyObject))
  }

  func testCheckPermissionReturnsAWireName() {
    let plugin = CardScannerPlusIosPlugin(textures: StubTextureRegistry())
    let reply = invoke(plugin, FlutterMethodCall(methodName: "checkPermission", arguments: nil))
    XCTAssertTrue(
      ["notDetermined", "granted", "permanentlyDenied", "restricted"].contains(reply as? String))
  }

  func testRecognizeImageRejectsUndecodableBytes() {
    let plugin = CardScannerPlusIosPlugin(textures: StubTextureRegistry())
    let reply = invoke(
      plugin,
      FlutterMethodCall(
        methodName: "recognizeImage",
        arguments: ["bytes": FlutterStandardTypedData(bytes: Data([1, 2, 3]))]))
    XCTAssertEqual((reply as? FlutterError)?.code, "invalidImage")
  }

  func testRecognizeImageReturnsAFrame() throws {
    let plugin = CardScannerPlusIosPlugin(textures: StubTextureRegistry())
    let image = renderCard(lines: [("4242 4242 4242 4242", CGPoint(x: 60, y: 260))])
    let png = try XCTUnwrap(UIImage(cgImage: image).pngData())
    let reply = invoke(
      plugin,
      FlutterMethodCall(
        methodName: "recognizeImage", arguments: ["bytes": FlutterStandardTypedData(bytes: png)]))
    let frame = try XCTUnwrap(reply as? [String: Any], "\(String(describing: reply))")
    XCTAssertEqual(frame["imageWidth"] as? Int, image.width)
    XCTAssertEqual(frame["imageHeight"] as? Int, image.height)
    let lines = try XCTUnwrap(frame["lines"] as? [[String: Any]])
    XCTAssertTrue(
      lines.contains { digits($0["text"] as? String) == "4242424242424242" }, "\(lines)")
  }

  // MARK: - Vision on generated cards

  func testRecognizesARowNumberWithTopLeftBoxes() throws {
    let image = renderCard(lines: [
      ("4242 4242 4242 4242", CGPoint(x: 60, y: 260)),
      ("JANE DOE", CGPoint(x: 60, y: 420)),
    ])
    let lines = try recognize(image)
    let number = try XCTUnwrap(
      lines.first { digits($0.text) == "4242424242424242" }, "\(lines.map(\.text))")
    let name = try XCTUnwrap(lines.first { $0.text.contains("JANE") }, "\(lines.map(\.text))")
    // Drawn at y = 260 and 420 of 600: the number is above the name.
    XCTAssertLessThan(number.box.top, name.box.top)
    XCTAssertEqual(number.box.centerY, (260 + 30) / 600, accuracy: 0.06)
    XCTAssertEqual(number.box.left, 60 / 960, accuracy: 0.04)
  }

  func testRecognizesABoxedColumn() throws {
    let groups = ["4464", "0400", "0000", "0007"]
    let image = renderCard(
      lines: groups.enumerated().map { index, group in
        (group, CGPoint(x: 80, y: 90 + CGFloat(index) * 110))
      },
      boxed: true)
    let lines = try recognize(image).sorted { $0.box.top < $1.box.top }
    print("Boxed column read as:", lines.map(\.text))
    // Every group is found, top to bottom, and left-aligned.
    let found = groups.compactMap { group in
      lines.first { digits($0.text)?.contains(group) == true }
    }
    XCTAssertEqual(found.count, 4, "\(lines.map(\.text))")
    XCTAssertEqual(found.map(\.box.top), found.map(\.box.top).sorted())
    let lefts = found.map(\.box.left)
    XCTAssertLessThan((lefts.max() ?? 0) - (lefts.min() ?? 0), 0.06)
  }

  func testRegionOfInterestLimitsTheSearchAndKeepsGlobalBoxes() throws {
    let image = renderCard(lines: [
      ("BANK OF EXAMPLE", CGPoint(x: 60, y: 60)),
      ("4242 4242 4242 4242", CGPoint(x: 60, y: 400)),
    ])
    let roi = NormalizedBox(left: 0, top: 0.5, width: 1, height: 0.5)
    let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
    let lines = try TextRecognizer().recognize(
      handler: handler, regionOfInterest: roi, mode: .accurate)
    XCTAssertFalse(lines.contains { $0.text.contains("BANK") }, "outside the region")
    let number = try XCTUnwrap(lines.first { digits($0.text) == "4242424242424242" })
    XCTAssertEqual(
      number.box.centerY, (400 + 30) / 600, accuracy: 0.06, "relative to the whole image")
  }

  func testStillImagesApplyTheirExifOrientation() throws {
    let upright = renderCard(lines: [("4242 4242 4242 4242", CGPoint(x: 60, y: 260))])
    // Store the pixels turned a quarter left, tagged "rotate right to view".
    let stored = UIGraphicsImageRenderer(
      size: CGSize(width: upright.height, height: upright.width), format: Self.format
    ).image { _ in
      UIImage(cgImage: upright, scale: 1, orientation: .left).draw(at: .zero)
    }.cgImage!
    let data = NSMutableData()
    let destination = try XCTUnwrap(
      CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(
      destination, stored,
      [kCGImagePropertyOrientation: CGImagePropertyOrientation.right.rawValue] as CFDictionary)
    XCTAssertTrue(CGImageDestinationFinalize(destination))

    guard case .success(let frame) = StillImageRecognizer.recognize(data: data as Data) else {
      return XCTFail("recognition failed")
    }
    XCTAssertEqual(frame["imageWidth"] as? Int, upright.width)
    XCTAssertEqual(frame["imageHeight"] as? Int, upright.height)
    let lines = try XCTUnwrap(frame["lines"] as? [[String: Any]])
    let number = try XCTUnwrap(
      lines.first { digits($0["text"] as? String) == "4242424242424242" }, "\(lines)")
    let box = try XCTUnwrap(NormalizedBox(wire: number["box"]))
    XCTAssertEqual(box.centerY, (260 + 30) / 600, accuracy: 0.06)
  }

  // MARK: - Helpers

  private static let format: UIGraphicsImageRendererFormat = {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    return format
  }()

  /// A 960 × 600 white card with black text, optionally boxed per line.
  private func renderCard(lines: [(String, CGPoint)], boxed: Bool = false) -> CGImage {
    let size = CGSize(width: 960, height: 600)
    let font = UIFont.monospacedSystemFont(ofSize: 52, weight: .semibold)
    let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.black]
    return UIGraphicsImageRenderer(size: size, format: Self.format).image { context in
      UIColor.white.setFill()
      context.fill(CGRect(origin: .zero, size: size))
      for (text, origin) in lines {
        let string = NSAttributedString(string: text, attributes: attributes)
        string.draw(at: origin)
        if boxed {
          let bounds = CGRect(origin: origin, size: string.size()).insetBy(dx: -14, dy: -8)
          UIColor.black.setStroke()
          let path = UIBezierPath(rect: bounds)
          path.lineWidth = 3
          path.stroke()
        }
      }
    }.cgImage!
  }

  private func recognize(_ image: CGImage) throws -> [RecognizedLine] {
    let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
    return try TextRecognizer().recognize(
      handler: handler, regionOfInterest: nil, mode: .accurate)
  }

  private func digits(_ text: String?) -> String? {
    text.map { String($0.filter(\.isNumber)) }
  }

  /// Calls the plugin and waits for its reply.
  private func invoke(_ plugin: CardScannerPlusIosPlugin, _ call: FlutterMethodCall) -> Any? {
    let replied = expectation(description: call.method)
    var reply: Any?
    plugin.handle(call) { value in
      reply = value
      replied.fulfill()
    }
    wait(for: [replied], timeout: 20)
    return reply
  }

  private func assertClose(
    _ actual: NormalizedBox, _ expected: NormalizedBox,
    file: StaticString = #filePath, line: UInt = #line
  ) {
    for (a, e) in zip(actual.wire, expected.wire) {
      XCTAssertEqual(a, e, accuracy: 1e-9, file: file, line: line)
    }
  }
}

/// A texture registry that hands out ids and draws nothing.
private final class StubTextureRegistry: NSObject, FlutterTextureRegistry {
  private var nextId: Int64 = 1

  func register(_ texture: FlutterTexture) -> Int64 {
    defer { nextId += 1 }
    return nextId
  }

  func textureFrameAvailable(_ textureId: Int64) {}

  func unregisterTexture(_ textureId: Int64) {}
}
