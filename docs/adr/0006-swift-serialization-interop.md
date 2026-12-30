# 6. Swift Serialization JSON interoperability

Date: 2026-12-30. Status: accepted.

## Context

Swift Serialization 0.1.0 supplies JSON serialization protocols, but requires Swift 6.4 and Apple deployment
targets 27. HARKit supports Swift 6.2 and older Apple deployment targets. SwiftPM does not support a separate
platform floor for a conditional target dependency.

## Decision

- `SWIFT_SERIALIZATION=1` opts the package manifest into Swift Serialization 0.1.x (starting at 0.1.0) and raises HARKit's declared
  Apple deployment floors to 27. It must be set during resolution and every build that uses this configuration.
- When that switch is set, the optional `Serialization` trait gives `HAR.Archive` the JSON-specific protocols
  and convenience JSON methods. The trait is not enabled by default.
- The conformance uses a `JSONPrimitive` bridge to the existing `Codable` implementation. This preserves
  HAR-specific coding semantics without relying on the upstream 0.1.0 Codable adapter, which traps on encoding
  errors. Bridge errors do not include archive contents.

## Consequences

- Without the switch, the existing platform and Swift requirements, dependencies and API are unchanged.
- The switch affects the manifest even when the trait is not selected. A consumer must opt in explicitly and
  support the raised platform floors. Package resolution now also includes swift-serialization and swift-syntax.
- The bridge does extra parsing and encoding; it is for interoperability rather than performance. JSON output
  is not promised to have sorted keys. Existing Foundation methods remain unchanged.
