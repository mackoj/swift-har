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
        // No dependencies unless a trait asks for one; uses FoundationEssentials where available.
        .library(name: "HARKit", targets: ["HARKit"])
    ],
    traits: [
        .default(enabledTraits: defaultTraits),
        .trait(name: "URLRequest", description: "Convert Foundation URLRequest, HTTPURLResponse and task metrics."),
        .trait(name: "HTTPRequest", description: "Convert swift-http-types HTTPRequest and HTTPResponse values."),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-http-types", from: "1.5.1")
    ],
    targets: [
        .target(
            name: "HARKit",
            dependencies: [httpTypes],
            swiftSettings: adapterSettings + strictSettings
        ),
        .testTarget(
            name: "HARKitTests",
            dependencies: ["HARKit", httpTypes],
            swiftSettings: adapterSettings + strictSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)

// No adapter is on by default. Swift Package Index (and the soundness workflow) set SPI_GENERATE_DOCS, so that
// the API reference includes both: neither can pass `--traits`.
var defaultTraits: Set<String> {
    Context.environment["SPI_GENERATE_DOCS"] == nil ? [] : ["URLRequest", "HTTPRequest"]
}

var httpTypes: Target.Dependency {
    .product(name: "HTTPTypes", package: "swift-http-types", condition: .when(traits: ["HTTPRequest"]))
}

// `canImport(HTTPTypes)` can be true with the trait off (another package built the module), so each adapter is
// guarded by its own define.
var adapterSettings: [SwiftSetting] {
    [
        .define("HARKIT_URLREQUEST", .when(traits: ["URLRequest"])),
        .define("HARKIT_HTTPREQUEST", .when(traits: ["HTTPRequest"])),
    ]
}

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
