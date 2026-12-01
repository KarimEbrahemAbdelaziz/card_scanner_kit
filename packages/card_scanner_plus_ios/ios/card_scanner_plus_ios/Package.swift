// swift-tools-version: 5.9
// Swift Package Manager manifest for the iOS implementation of card_scanner_plus.
// The same sources are also exposed through CocoaPods (../card_scanner_plus_ios.podspec).
// Keep both in sync.

import PackageDescription

let package = Package(
    name: "card_scanner_plus_ios",
    platforms: [
        // Minimum deployment target. Keep in sync with the podspec and the example app.
        .iOS("15.1")
    ],
    products: [
        .library(name: "card-scanner-plus-ios", targets: ["card_scanner_plus_ios"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "card_scanner_plus_ios",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
