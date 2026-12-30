// swift-tools-version: 6.2
import PackageDescription

let serializationEnabled = Context.environment["SWIFT_SERIALIZATION"] == "1"

// swift-har's benchmarks, on ordo-one/benchmark (https://www.swift.org/blog/benchmarks/). A separate
// package so the benchmark dependency stays out of HARKit's dependency budget. Run from the repository root:
// `swift package --package-path Benchmarks benchmark`.
let package = Package(
    name: "Benchmarks",
    platforms: serializationEnabled ? [.macOS("27")] : [.macOS(.v15)],
    dependencies: [
        .package(name: "swift-har", path: "..", traits: serializationEnabled ? ["Serialization"] : []),
        .package(url: "https://github.com/ordo-one/benchmark.git", from: "1.43.2"),
    ],
    targets: [
        .executableTarget(
            name: "HARBenchmarks",
            dependencies: [
                .product(name: "Benchmark", package: "benchmark"),
                .product(name: "HARKit", package: "swift-har"),
            ],
            path: "Benchmarks/HARBenchmarks",
            swiftSettings: strictSettings + (serializationEnabled ? [.define("HARKIT_SERIALIZATION")] : []),
            plugins: [
                .plugin(name: "BenchmarkPlugin", package: "benchmark")
            ]
        ),
        // Reads two `benchmark --format markdown` outputs and prints each benchmark's p50 before and after.
        .executableTarget(name: "p50", path: "Tools/P50", swiftSettings: strictSettings),
        // Reads an exported Time Profiler table and prints the hottest functions (scripts/profile.sh).
        .executableTarget(name: "hotspots", path: "Tools/Hotspots", swiftSettings: strictSettings),
    ],
    swiftLanguageModes: [.v6]
)

// The same settings as the library's targets (see the root `Package.swift`).
var strictSettings: [SwiftSetting] {
    [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .treatAllWarnings(as: .error),
    ]
}
