# Changelog

All notable changes to this package. Versions follow [Semantic Versioning](https://semver.org); before 1.0, a minor version may contain breaking changes, listed under **Breaking**.

## 0.2.0 — 2026-12-30

### Breaking

- The `HARKitURLSession` product is removed. Its conversions are now in `HARKit` behind the `URLRequest` package trait, which is off by default: add `traits: ["URLRequest"]` to the package dependency, depend on `HARKit` and `import HARKit`.
- Requires Swift 6.2 or later (was 6.0). The package is built with strict memory safety (SE-0458), `ExistentialAny`, `InternalImportsByDefault`, `MemberImportVisibility` and warnings as errors. The public API is otherwise unchanged.

### Added

- `HTTPRequest` package trait: `HAR.Request(_:baseURL:body:httpVersion:)` from swift-http-types' `HTTPRequest` (throws `HAR.HTTPRequestError`) and `HAR.Response(_:body:httpVersion:)` from `HTTPResponse`.

### Changed

- Header and attribute names are compared without an unsafe buffer. Checking a body for UTF-8 and writing dates still use one each, marked `unsafe` with the reason they are safe.

## 0.1.1 — 2026-11-14

### Changed

- Building requests, responses and entries is about 25% faster with a fifth fewer allocations; writing and reading HAR files allocates 2 to 5% less. Behaviour is unchanged. Numbers and what changed are in `docs/performance.md`.

## 0.1.0 — 2026-10-30

First release.

### Added

- `HARKit`: one `Codable`, `Hashable`, `Sendable` type per HAR 1.2 object (`HAR.Archive`, `Log`, `Creator`, `Page`, `PageTimings`, `Entry`, `Request`, `Response`, `Header`, `QueryParameter`, `Cookie`, `PostData`, `PostParameter`, `Content`, `Cache`, `CacheEntry`, `Timings`).
- Builders from plain values: `HAR.Request(method:url:httpVersion:headers:body:)`, `HAR.Response(status:statusText:httpVersion:headers:body:)`, `HAR.Content(body:mimeType:)` and `HAR.PostData(body:mimeType:)`. They derive the query string, cookies (with RFC 6265 `Set-Cookie` parsing), post data, content text or base64, redirect URL and sizes.
- `HAR.Timings` validates HAR 1.2's rules and throws `HAR.TimingsError`; `HAR.Entry.time` is computed from the timings.
- JSON: `HAR.Archive.jsonData(prettyPrinted:)` and lenient `HAR.Archive(json:)`, which ignores a byte order mark.
- `HARKitURLSession`: `HAR.Request(_:httpVersion:)` from `URLRequest`, `HAR.Response(_:body:httpVersion:)` from `HTTPURLResponse`, and `HAR.Timings(_:)` from `URLSessionTaskTransactionMetrics`.
