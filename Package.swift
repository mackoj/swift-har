// swift-tools-version: 6.2
import PackageDescription

// Swift Serialization 0.1.0 requires Swift 6.4 and Apple platforms 27. SwiftPM has no per-trait
// platform floors, so the manifest switch leaves the default dependency and deployment budget intact.
let serializationEnabled = Context.environment["SWIFT_SERIALIZATION"] == "1"

let package = Package(
    name: "swift-har",
    platforms: serializationEnabled
        ? [.macOS("27"), .iOS("27"), .tvOS("27"), .watchOS("27"), .visionOS("27")]
        : [.macOS(.v13), .iOS(.v16), .tvOS(.v16), .watchOS(.v9), .visionOS(.v1)],
    products: [
        // HAR 1.2 models, entry builders from plain values, and JSON serialization.
        // No dependencies unless a trait asks for one; uses FoundationEssentials where available.
        .library(name: "HARKit", targets: ["HARKit"])
    ],
    traits: Set([
        .default(enabledTraits: defaultTraits),
        .trait(name: "URLRequest", description: "Convert Foundation URLRequest, HTTPURLResponse and task metrics."),
        .trait(name: "HTTPRequest", description: "Convert swift-http-types HTTPRequest and HTTPResponse values."),
    ]).union(serializationTraits),
    dependencies: [
        .package(url: "https://github.com/apple/swift-http-types", from: "1.5.1")
    ] + serializationDependencies,
    targets: [
        .target(
            name: "HARKit",
            dependencies: [httpTypes] + serializationProduct,
            swiftSettings: adapterSettings + strictSettings
        ),
        .testTarget(
            name: "HARKitTests",
            dependencies: ["HARKit", httpTypes] + serializationProduct,
            swiftSettings: adapterSettings + strictSettings
        ),
    ],
    swiftLanguageModes: [.v6]
)

// No trait is on by default. Swift Package Index and the soundness workflow set SPI_GENERATE_DOCS so the API
// reference includes both adapters. Serialization is also included when its manifest switch is set.
var defaultTraits: Set<String> {
    Context.environment["SPI_GENERATE_DOCS"] == nil
        ? [] : Set(["URLRequest", "HTTPRequest"] + (serializationEnabled ? ["Serialization"] : []))
}

var serializationTraits: Set<Trait> {
    serializationEnabled ? [.trait(name: "Serialization", description: "Enable swift-serialization JSON support.")] : []
}

var serializationDependencies: [Package.Dependency] {
    serializationEnabled
        ? [.package(url: "https://github.com/swiftlang/swift-serialization", .upToNextMinor(from: "0.1.0"))]
        : []
}

var serializationProduct: [Target.Dependency] {
    serializationEnabled
        ? [
            .product(
                name: "Serialization", package: "swift-serialization", condition: .when(traits: ["Serialization"])),
            .product(
                name: "SerializationJSON", package: "swift-serialization", condition: .when(traits: ["Serialization"])),
        ]
        : []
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
    ] + (serializationEnabled ? [.define("HARKIT_SERIALIZATION", .when(traits: ["Serialization"]))] : [])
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
