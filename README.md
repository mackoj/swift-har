# swift-har

[![CI](https://github.com/mackoj/swift-har/actions/workflows/ci.yml/badge.svg)](https://github.com/mackoj/swift-har/actions/workflows/ci.yml)
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fmackoj%2Fswift-har%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/mackoj/swift-har)
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fmackoj%2Fswift-har%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/mackoj/swift-har)

Export HTTP traffic as [HTTP Archive (HAR) 1.2](http://www.softwareishard.com/blog/har-12-spec/) JSON from Swift: build a HAR entry from a request and its response, collect entries in a log, and write the file that browsers' developer tools, Charles, Proxyman and HAR viewers open. Overview and examples: [mackoj.github.io/swift-har](https://mackoj.github.io/swift-har/).

- **Export only.** The package represents and serializes traffic. It makes no network requests, does not capture traffic for you and works with any HTTP client.
- **Honest about missing data.** It never reads the clock, invents timings or guesses a body. Unknown sizes are `-1` and unknown optional fields are omitted, as HAR 1.2 prescribes. Values only you know (start time, timings, a response) are required inputs.
- **Small API.** One `Codable`, `Hashable`, `Sendable` value type per HAR object, plus builders that derive the redundant fields (query string, cookies, post data, content encoding, redirect URL).
- **FoundationEssentials.** `HARKit` has no dependencies and imports `FoundationEssentials` where it exists, so on Linux it does not link full Foundation or FoundationNetworking.
- **Request adapters are opt-in.** The `URLRequest` and `HTTPRequest` [package traits](#installation) add converters for Foundation's and [swift-http-types](https://github.com/apple/swift-http-types)' requests and responses. Neither is on by default.
- **Swift 6**, strict concurrency, Linux and Apple platforms.

## Installation

```swift
dependencies: [
    // Name the adapters you want, or leave `traits` out for the core alone.
    .package(url: "https://github.com/mackoj/swift-har.git", from: "0.2.0", traits: ["URLRequest"]),
],
targets: [
    .target(name: "MyApp", dependencies: [
        .product(name: "HARKit", package: "swift-har"),
    ]),
]
```

Requires Swift 6.2+. Platforms: Linux, macOS 13+, iOS 16+, tvOS 16+, watchOS 9+, visionOS 1+.

`HARKit` is the only product. It holds the HAR 1.2 models, the builders from plain values and JSON, and depends on FoundationEssentials (Foundation where it is missing). Each trait adds converters:

| Trait         | Adds                                                                 | Also links                                |
|---------------|----------------------------------------------------------------------|-------------------------------------------|
| `URLRequest`  | Builders from `URLRequest`, `HTTPURLResponse` and task metrics        | Foundation, FoundationNetworking on Linux |
| `HTTPRequest` | Builders from `HTTPRequest` and `HTTPResponse`                        | swift-http-types (`HTTPTypes`)            |
| `Serialization` | Swift Serialization JSON protocols for `HAR.Archive` and JSON helpers | swift-serialization 0.1.x; see [requirements](#swift-serialization) |

Use `traits: ["HTTPRequest"]` for HTTPTypes without full Foundation, or `traits: ["URLRequest", "HTTPRequest"]` for both.

**Migrating from `HARKitURLSession` (0.1.x):** enable the `URLRequest` trait, depend on the `HARKit` product and replace `import HARKitURLSession` with `import HARKit`. The API is otherwise unchanged.

Any other request type works without a trait: pass its method, URL, headers and body to the plain-value initializers below.

## Usage

### Building an entry

```swift
import HARKit

let requestStart = Date() // when you sent the request

let request = HAR.Request(
    method: "POST",
    url: URL(string: "https://api.example.com/pets?limit=10#top")!,
    httpVersion: "HTTP/1.1",
    headers: [
        HAR.Header(name: "Content-Type", value: "application/json"),
        HAR.Header(name: "Cookie", value: "session=abc123"),
    ],
    body: Data(#"{"name":"Rex"}"#.utf8)
)
let response = HAR.Response(
    status: 201,
    statusText: "Created",
    httpVersion: "HTTP/1.1",
    headers: [
        HAR.Header(name: "Content-Type", value: "application/json"),
        HAR.Header(name: "Set-Cookie", value: "theme=dark; Path=/; HttpOnly"),
    ],
    body: Data(#"{"id":42}"#.utf8)
)
let timings = try HAR.Timings(dns: -1, connect: -1, send: 1.2, wait: 85.4, receive: 3.1)

let entry = HAR.Entry(startedDateTime: requestStart, request: request, response: response, timings: timings)
```

From what you pass in, the builders derive:

| Field                         | Derived from                                                                                     |
|-------------------------------|--------------------------------------------------------------------------------------------------|
| `request.url`                 | the URL without its fragment (`https://api.example.com/pets?limit=10`)                           |
| `request.queryString`         | the URL query, split on `&` and percent-decoded                                                  |
| `request.cookies`             | `Cookie` headers                                                                                 |
| `request.postData`            | the body as `text`, or `params` for `application/x-www-form-urlencoded`, when it is UTF-8 text  |
| `request.bodySize`            | the body's byte count (0 without a body)                                                         |
| `response.content`            | the body and `Content-Type`: plain `text` for UTF-8 text, base64 with `encoding` otherwise      |
| `response.cookies`            | `Set-Cookie` headers (RFC 6265 parsing, `Expires` converted to ISO 8601)                         |
| `response.redirectURL`        | the `Location` header                                                                            |
| `response.bodySize`           | the body's byte count, or `-1` when a `Content-Encoding` means the transferred size is unknown  |
| `headersSize`                 | always `-1`: the bytes on the wire depend on the HTTP version and on headers the client adds     |
| `entry.time`                  | the sum of the timings, as HAR 1.2 requires                                                      |

Every model also has a memberwise initializer, and every field is a `var`, so you can set anything the builders cannot know, such as `headersSize`, `content.compression`, `serverIPAddress` or `pageref`.

### Writing the file

```swift
let log = HAR.Log(creator: HAR.Creator(name: "MyApp", version: "1.0"), entries: [entry])
let data = try HAR.Archive(log: log).jsonData(prettyPrinted: true)
// Write `data` to a file named with a `.har` extension.
```

`jsonData` writes UTF-8 with sorted keys, so the same archive always gives the same bytes. The models are plain `Codable` types, so your own `JSONEncoder` works too.

### Swift Serialization

The optional `Serialization` trait gives `HAR.Archive` the `JSONSerializable` and `JSONDeserializable`
conformances from [swift-serialization 0.1.x](https://github.com/swiftlang/swift-serialization/tree/0.1.0)
(0.1.0 or later, before 0.2.0).
That package requires Swift 6.4 and Apple deployment targets 27 or later. To opt in:

1. Select the `Serialization` trait on the swift-har dependency, using a version that includes it:
   `.package(url: "https://github.com/mackoj/swift-har.git", from: "<version>", traits: ["Serialization"])`.
2. Set `SWIFT_SERIALIZATION=1` in the environment **for package resolution and every build/test invocation**,
   including the Xcode process when using Xcode. This switch raises swift-har's declared Apple platform floors to 27
   and adds the optional dependency, even if the trait is not selected. Your application and other packages that
   depend on HARKit must also support those deployment targets.
3. Use Swift 6.4 or newer. Without the switch, the trait is unavailable and the existing Swift 6.2 and platform
   requirements are unchanged. The switch is build configuration, not a feature flag for a running app.

```swift
// With SWIFT_SERIALIZATION=1 and the Serialization trait:
let data = try archive.serializationJSONData()
let restored = try HAR.Archive(serializationJSON: data)
```

Or pass `HAR.Archive` directly to `JSONSerializer` and `JSONDeserializer` from `SerializationJSON`.
The conformance bridges through a JSON value and the existing `Codable` representation; it is intended for
interoperability, **not speed**. Unlike `jsonData()`, its output does not promise sorted keys. The convenience
initializer ignores a leading UTF-8 BOM; the upstream deserializer's direct entry point does not add that handling.
See [performance](docs/performance.md) for measurements.

### Reading a file

```swift
let archive = try HAR.Archive(json: data)
for entry in archive.log.entries {
    print(entry.request.method, entry.request.url, entry.response.status, entry.time)
}
```

Decoding is lenient, so files from browsers and proxies load. A byte order mark, custom `_fields` and unknown fields are ignored. Values HAR 1.2 forbids but other writers produce, such as `-1` in `timings.send`, are kept.

### From URLSession

With the `URLRequest` trait, `HARKit` converts URLSession's types.

```swift
import Foundation
import HARKit

/// Call from `urlSession(_:task:didFinishCollecting:)` with the body you received.
func harEntry(task: URLSessionTask, body: Data, metrics: URLSessionTaskMetrics) throws -> HAR.Entry? {
    guard let sent = task.currentRequest ?? task.originalRequest,
        let received = task.response as? HTTPURLResponse,
        let transaction = metrics.transactionMetrics.last,
        let timings = HAR.Timings(transaction)
    else { return nil }
    let httpVersion = transaction.networkProtocolName ?? ""
    return HAR.Entry(
        startedDateTime: transaction.fetchStartDate ?? metrics.taskInterval.start,
        request: try HAR.Request(sent, httpVersion: httpVersion),
        response: HAR.Response(received, body: body, httpVersion: httpVersion),
        timings: timings
    )
}
```

Some details come from how URLSession works:

- **Headers are sorted by name.** `URLRequest` and `HTTPURLResponse` keep neither the order nor the repetitions of headers. Foundation joins repeated `Set-Cookie` headers with commas, and they are split back into separate cookies.
- **Cookies and headers URLSession adds while sending** (from `HTTPCookieStorage`, `Accept-Encoding`, `User-Agent`) are not in `currentRequest` and so are missing.
- **`statusText` is empty**, because `HTTPURLResponse` has no reason phrase.
- **An `httpBodyStream` body** is left out, with `bodySize: -1`, because reading it would consume it.
- **The response body URLSession delivers is decompressed**, so `bodySize` is `-1` when the response had a `Content-Encoding`.
- **`HAR.Timings(_:)` maps a `URLSessionTaskTransactionMetrics`.** It returns `nil` when the transaction recorded no request and response dates, as for a response served from the local cache, or when they are out of order. `dns`, `connect` and `ssl` are `-1` on a reused connection. Phase durations are rounded to the microsecond. swift-corelibs-foundation records few metrics on Linux, so there you usually supply timings yourself.

### From HTTPTypes

With the `HTTPRequest` trait, `HARKit` converts [swift-http-types](https://github.com/apple/swift-http-types)' `HTTPRequest` and `HTTPResponse`. Add the package's `HTTPTypes` product to your target to import it.

```swift
import HARKit
import HTTPTypes

let httpRequest = HTTPRequest(method: .get, scheme: nil, authority: nil, path: "/pets?limit=10")
let httpResponse = HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"])
let entry = HAR.Entry(
    startedDateTime: requestStart,
    request: try HAR.Request(httpRequest, baseURL: URL(string: "https://api.example.com/v1")!, httpVersion: "HTTP/1.1"),
    response: HAR.Response(httpResponse, body: Data("[]".utf8), httpVersion: "HTTP/1.1"),
    timings: try HAR.Timings(send: 1.2, wait: 85.4, receive: 3.1)
)
// entry.request.url == "https://api.example.com/v1/pets?limit=10"
```

- **The URL.** The request's path is appended to the base URL's path and replaces its query. A `scheme` or `authority` on the request replaces the base URL's, and the path is then the whole path.
- **Headers keep their order and repetitions.** No `Host` header is added from the authority.
- **Bodies are yours to pass**, since `HTTPRequest` and `HTTPResponse` do not hold them. Without one, the request's `bodySize` is 0.
- **`statusText`** is the status's `reasonPhrase`. `.ok` carries `OK` whatever the HTTP version, so for HTTP/2 and later, which send no phrase, use a status without one (`HTTPResponse.Status(code: 200)`) if you want it left empty.

## When data is missing

HAR 1.2 has a "not available" value for some fields and none for others. The package never fills the gap for you.

- **No timings.** `send`, `wait` and `receive` are required and must be non-negative, and `entry.time` must equal the sum of the timings. Because there is no "not measured" value for them, `HAR.Timings` has no default ([ADR 0002](docs/adr/0002-callers-supply-timings.md)). Pass what you measured, and leave out `blocked`, `dns`, `connect` and `ssl` (or use `-1` when a phase does not apply, like `connect` on a reused connection). If you measured nothing, it is your call what to write. Zeros with a comment are valid and honest:

  ```swift
  let unmeasured = try HAR.Timings(send: 0, wait: 0, receive: 0, comment: "Timings were not measured")
  ```

- **No response** (the request failed, was cancelled or is still running). HAR 1.2 requires a response, so `HAR.Entry` requires one too ([ADR 0001](docs/adr/0001-entries-require-a-response.md)). Leave the request out, or write the placeholder browsers use, stating it yourself:

  ```swift
  let failed = HAR.Response(
      status: 0, statusText: "", httpVersion: "",
      content: HAR.Content(size: 0, mimeType: ""),
      comment: "The request timed out"
  )
  ```

- **Body not captured.** `HAR.Response(…, body:)` takes the body you have, and an empty `Data` means the body was empty. If you did not capture it, build `HAR.Content` yourself with the memberwise initializer and no `text`.
- **Unknown sizes.** `headersSize` and `bodySize` are `-1` when not known; `content.compression` is omitted.
- **Unknown HTTP version or reason phrase.** Pass an empty string. HTTP/2 and later have no reason phrase.

## Specification notes

Where HAR 1.2 leaves a choice open, or where this package departs from the letter of the text, the behaviour is:

- **`entry.time` is computed.** It is always the sum of the timings, excluding `-1` values and `ssl` (which `connect` already includes). A `time` read from a file is ignored.
- **`ssl` must fit in `connect`.** `HAR.Timings` rejects a measured `ssl` larger than `connect`, or one without `connect`. Negative or non-finite `send`, `wait` and `receive`, and optional phases other than `-1` or non-negative, are rejected as well (`HAR.TimingsError`).
- **Binary request bodies are left out.** HAR 1.2 `postData` has no `encoding` (that is a 1.3 proposal), so a body that is not UTF-8 text gets no `postData`. `bodySize` still counts it ([ADR 0004](docs/adr/0004-request-bodies-without-text.md)). This includes `multipart/form-data`. Response bodies are never lost: binary content is base64-encoded with `encoding: "base64"`.
- **What counts as text.** A body is written as `text` when its media type is `text/*`, `*/*+json`, `*/*+xml`, JSON, XML, JavaScript, GraphQL, NDJSON, YAML, SQL or a URL-encoded form, it declares no charset other than UTF-8 or ASCII, and the bytes are valid UTF-8. The body is not transcoded from other charsets.
- **`text` or `params`, never both.** URL-encoded form bodies become `params` (with `+` as space), as HAR 1.2 makes the two fields mutually exclusive. When decoding a file that has both, `text` wins.
- **Query strings.** Values are percent-decoded, `+` is kept as is (only form bodies use it for a space), a parameter without `=` has an empty value, and a malformed escape is kept as written.
- **Cookies.** A `Cookie` pair without `=` becomes a cookie with an empty name, as browsers treat it. Set-Cookie values joined with commas are split again. `Max-Age`, `SameSite` and other attributes are ignored, and `Domain` and `Path` are kept as sent. Request cookies have only a name and a value.
- **Request URL from `HTTPRequest`.** It is resolved against the `baseURL` you pass, as described in [From HTTPTypes](#from-httptypes). The asterisk form (`OPTIONS *`) gives the URL without a path.
- **Dates.** They are written in UTC with millisecond precision (`2009-04-16T12:07:23.596Z`). When reading, any offset is accepted, but the offset itself is not kept. Cache entry dates stay strings, because HAR 1.2 does not specify their format.
- **`mimeType` with no `Content-Type`** is an empty string, not a guessed type.
- **Entries are sorted** by `startedDateTime` when a `HAR.Log` is created (ties keep their order), as HAR 1.2 prefers.
- **Custom fields** (`_name`) are neither written nor kept when decoding.
- **Swift Serialization JSON.** The opt-in conformance uses the existing HAR 1.2 `Codable` representation;
  JSON formatting and parser acceptance can differ from Foundation's codec.
- **Cache.** `HAR.Cache()` is `{}`, meaning no information. `.noEntry` writes `null`.
- **Privacy.** A HAR file contains whatever you put in it, cookies and `Authorization` headers included. Redact headers and bodies before building entries from sensitive traffic.

## Development

- **Tests.** `swift test` covers the core; `swift test --traits URLRequest,HTTPRequest` adds both adapters.
- **Serialization tests.** On Swift 6.4: `SWIFT_SERIALIZATION=1 swift test --traits Serialization`.
- **Performance.** `Benchmarks/` is a separate package on package-benchmark that measures building entries, encoding a large log and decoding it. To run it: `swift package --package-path Benchmarks benchmark`. [docs/performance.md](docs/performance.md) explains how to compare and profile, and lists what has paid off.
- **Architecture rules.** `Architecture/` checks the mechanical part of [CODING_STANDARDS.md](CODING_STANDARDS.md) and [CONSTRAINTS.md](CONSTRAINTS.md) with [swift-llm-check](https://github.com/mackoj/swift-llm-check): purity, import budgets, model conformances and test hygiene. To run it: `swift test --package-path Architecture` (macOS). The rules are listed in [docs/architecture-rules.md](docs/architecture-rules.md).
- Contributor and agent notes are in [AGENTS.md](AGENTS.md). Decisions are in [docs/adr](docs/adr).

## Sources

- The HAR 1.2 specification by Jan Odvarko, read through its GitHub mirror [ahmadnassri/har-spec](https://github.com/ahmadnassri/har-spec/blob/master/versions/1.2.md).
- The [ahmadnassri/har-schema](https://github.com/ahmadnassri/har-schema) JSON schemas (ISC), used as a reference for which fields validators require. Nothing from it is copied.
- Edge cases (form bodies, multipart, binary post data, sorted export) were inspired by the tests of [google/martian](https://github.com/google/martian/tree/master/har) (Apache 2.0). The tests here were written independently from the specification.

## License

MIT, see [LICENSE](LICENSE).
