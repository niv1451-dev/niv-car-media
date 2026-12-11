// swift-tools-version: 6.0
//
// NivCarMediaCore — platform-independent domain and presentation logic for NIV CAR MEDIA.
// It depends only on Foundation and Observation, so it builds and tests on
// macOS, iOS, Linux and Windows. All UI (SwiftUI/UIKit) lives in the app target.

import PackageDescription

let package = Package(
    name: "NivCarMediaCore",
    defaultLocalization: "he",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "NivCarMediaCore", targets: ["NivCarMediaCore"]),
    ],
    targets: [
        .target(
            name: "NivCarMediaCore",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny"),
            ]
        ),
        .testTarget(
            name: "NivCarMediaCoreTests",
            dependencies: ["NivCarMediaCore"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
