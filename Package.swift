// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "swift-har",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1),
    ],
    products: [
        // HAR 1.2 models, entry builders from plain values, and JSON serialization.
        // No dependencies; uses FoundationEssentials where available.
        .library(name: "HARKit", targets: ["HARKit"]),
        // Conversions from URLRequest, HTTPURLResponse and URLSession task metrics.
        // Needs Foundation (and FoundationNetworking on Linux).
        .library(name: "HARKitURLSession", targets: ["HARKitURLSession"]),
    ],
    targets: [
        .target(name: "HARKit", swiftSettings: strictSettings),
        .target(
            name: "HARKitURLSession",
            dependencies: ["HARKit"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "HARKitTests",
            dependencies: ["HARKit"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "HARKitURLSessionTests",
            dependencies: ["HARKit", "HARKitURLSession"],
            swiftSettings: strictSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)

// Applied to every first-party target. `.strictMemorySafety()` (SE-0458) and `.treatAllWarnings(as:)` (SE-0480)
// need tools 6.2; `ExistentialAny` (SE-0335), `InternalImportsByDefault` (SE-0409) and `MemberImportVisibility`
// (SE-0444) are not yet on by default in the Swift 6 language mode.
var strictSettings: [SwiftSetting] {
    [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .treatAllWarnings(as: .error),
    ]
}
