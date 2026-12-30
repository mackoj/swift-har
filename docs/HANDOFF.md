# Handoff

Living status of the work, so anyone (human or agent) can pick it up after an interruption. Update it in every pull request: move items between sections and keep "Next" ordered.

Last updated: 2026-12-30

## Goal

A Swift package that exports HTTP traffic as HAR 1.2 JSON, scoped to representing and serializing (no networking), with a minimal public API, honest handling of missing data, and FoundationEssentials rather than Foundation in the core module. The original request and the decisions taken with the maintainer are in `docs/adr/` (0001–0004).

## Decisions taken with the maintainer

- No response → no entry: `HAR.Entry` requires a `HAR.Response` (ADR 0001).
- Timings are a required input; the library never invents them (ADR 0002).
- One product, `HARKit`, with opt-in `URLRequest` and `HTTPRequest` traits, like swift-curl 0.4.0 (ADR 0005, which supersedes 0003). Ships as 0.2.0.
- Prefer FoundationEssentials over Foundation everywhere possible.
- Commit, push, open, merge pull requests and tag often.

## Environment notes

- The HAR spec site (softwareishard.com) is blocked from the cloud sandbox; the GitHub mirror `ahmadnassri/har-spec` (`versions/1.2.md`) and the `ahmadnassri/har-schema` JSON schemas (ISC) were used instead.
- No Swift toolchain on the host: start `dockerd` and use the `swift:6.2` and `swift:6.3` (swift-format) images, e.g. `docker run --rm -v "$PWD":/src -w /src swift:6.2 swift test`.
- FoundationEssentials on Swift 6.0 has no `String.removingPercentEncoding`; `Date.ISO8601FormatStyle` truncates fractional seconds (format whole seconds and append rounded milliseconds).
- Cloud sessions cannot push git tags or create GitHub releases; leave tagging to the maintainer.
- `gh` GraphQL is unavailable; use `gh api` REST calls for pull requests (`/pulls/{n}/ccr/ready_for_review`, `PUT /pulls/{n}/merge`). Job logs are not downloadable from the sandbox; reproduce soundness checks locally (see below).
- DocC check locally: copy the tree, then run swiftlang/github-workflows' `check-docs.sh --doc-targets HARKit` with `SPI_GENERATE_DOCS=1` (turns both traits on) in `swift:6.3` with `--network host`, the proxy variables and `GIT_SSL_CAINFO=/root/.ccr/ca-bundle.crt` mounted.
- API breakage locally: `swift package diagnose-api-breaking-changes origin/main` in `swift:6.2`.
- Linux has no availability checking, so APIs newer than macOS 13 / iOS 16 (e.g. `String(validating:as:)`, macOS 15) only fail in the macOS CI job. Check availability of every new stdlib/Foundation API.
- Cross-module DocC symbol links do not resolve: refer to other packages' symbols in plain code spans.
- swift-corelibs-foundation rewrites header-name case in `HTTPURLResponse` (`ETag` → `Etag`); compare names case-insensitively in tests.

## Done

- PR #1 (merged): repository scaffolding: manifest, CI and soundness workflows, constraints, coding standards, glossary, ADRs, this file.
- PR #2 (merged): `HARKit` models for every HAR 1.2 object, JSON serialization (`HAR.Archive.jsonData`, `init(json:)`), builders `HAR.Request(method:url:httpVersion:headers:body:)`, `HAR.Response(status:statusText:httpVersion:headers:body:)`, `HAR.Content(body:mimeType:)`, `HAR.PostData(body:mimeType:)`, throwing `HAR.Timings`, cookie parsing (`Cookie`, `Set-Cookie`, RFC 6265 dates); README with usage, missing-data guidance and specification notes; `ReadmeTests`.

- PR #3 (merged): `HARKitURLSession`: `HAR.Request(_ URLRequest, httpVersion:)` (throws `HAR.URLRequestError.missingURL`), `HAR.Response(_ HTTPURLResponse, body:httpVersion:)`, `HAR.Timings(_ URLSessionTaskTransactionMetrics)` (compiles on Linux too; the date mapping is an internal initializer tested with `@testable`); README "From URLSession" section and its README test.

- 0.1.0 tagged and released.
- PR #5 (merged): `Architecture/` package with swift-llm-check rules, `.llm-check.yaml`, generated `docs/architecture-rules.md`, macOS CI step.
- PR #6 (merged): `Benchmarks/` package (package-benchmark, `Tools/P50`, `Tools/Hotspots`, `scripts/profile.sh`, `docs/performance.md`), built in CI; faster entry building and date handling. Released as 0.1.1.
- PR #7 (merged): `site/index.html` landing page and `pages.yml`, published at https://mackoj.github.io/swift-har/.
- PR #8: README badges, site link, development section; repository description, homepage and topics.
- `URLRequest` and `HTTPRequest` package traits replace the `HARKitURLSession` product (ADR 0005). Unreleased; ships as 0.2.0.
- Opt-in swift-serialization 0.1.x JSON interoperability for `HAR.Archive`, gated by
  `SWIFT_SERIALIZATION=1` and the `Serialization` trait. It bridges the `Codable` representation via a JSON value;
  it is not a performance optimization. Default toolchain and deployment requirements remain unchanged.

## In progress

- Nothing.

## Next

1. Ideas, not committed to: HAR 1.3 `postData.encoding` behind an explicit opt-in; an optional redaction helper for `Authorization`/`Cookie` headers; DocC catalog with a getting-started article.
