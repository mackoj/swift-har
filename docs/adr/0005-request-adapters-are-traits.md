# 5. Request adapters are package traits

Date: 2026-12-30. Status: accepted. Supersedes [ADR 0003](0003-two-products.md).

## Context

ADR 0003 put the URLSession conversions in a second product, `HARKitURLSession`. Clients of [swift-http-types](https://github.com/apple/swift-http-types) need the same conversions for `HTTPRequest` and `HTTPResponse`, which would mean a third product and a package dependency for everyone. [swift-curl 0.4.0](https://github.com/mackoj/swift-curl/releases/tag/0.4.0) solves this with SwiftPM traits (SE-0450).

## Decision

- One product, `HARKit`, with two traits, neither enabled by default:
  - `URLRequest`: initializers from `URLRequest`, `HTTPURLResponse` and URLSession task metrics. Imports Foundation, and FoundationNetworking on Linux.
  - `HTTPRequest`: initializers from `HTTPRequest` and `HTTPResponse`. Depends on swift-http-types.
- Each adapter is compiled behind its own define (`HARKIT_URLREQUEST`, `HARKIT_HTTPREQUEST`), not `canImport`, which can be true when another package built the module.
- Custom request types need no shared request model: `HAR.Request(method:url:httpVersion:headers:body:)` and `HAR.Response(status:statusText:httpVersion:headers:body:)` already take plain values.
- `HARKitURLSession` is removed rather than kept as a shim (breaking, pre-1.0).
- The manifest enables both traits when `SPI_GENERATE_DOCS` is set, because neither Swift Package Index nor the DocC check can pass `--traits`.

## Consequences

- Without a trait, `HARKit` still links no package dependency and no full Foundation where FoundationEssentials exists.
- swift-http-types is declared in the manifest, so SwiftPM may resolve it even when the trait is off.
- Building and testing must cover each trait combination (CI).
