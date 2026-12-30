// Compiled only with the `HTTPRequest` package trait (ADR 0005).
#if HARKIT_HTTPREQUEST
#if canImport(FoundationEssentials)
public import FoundationEssentials
#else
public import Foundation
#endif
public import HTTPTypes

extension HAR {
    /// Why an `HTTPRequest` could not be converted.
    public enum HTTPRequestError: Error, Hashable, Sendable {
        /// The request and the base URL do not give a URL, and HAR 1.2 requires one.
        case missingURL
    }
}

extension HAR.Request {
    /// Creates a request from an `HTTPRequest`, as `HAR.Request.init(method:url:httpVersion:headers:body:)` does.
    ///
    /// An `HTTPRequest` may carry only a path, so `HAR.Request.url` is resolved against `baseURL`:
    ///
    /// - The request's `scheme` and `authority`, when present, replace those of `baseURL`. The request's path is
    ///   then the whole path.
    /// - Otherwise the request's path is appended to the path of `baseURL`.
    /// - A request path, when present, also replaces the query of `baseURL`.
    ///
    /// `HAR.Request.headers` are `headerFields` in their order, repetitions included. A `Host` header is not added
    /// from the authority, and headers the client adds while sending are missing.
    ///
    /// - Parameters:
    ///   - request: The request that was sent.
    ///   - baseURL: The URL the request was sent to, or the prefix of its path.
    ///   - body: The body bytes as sent, or `nil` when the request has none. `HTTPRequest` does not contain them.
    ///   - httpVersion: For example `HTTP/1.1` or `h2`; empty when not known.
    /// - Throws: ``HAR/HTTPRequestError/missingURL`` when no URL can be made, for example from a malformed
    ///   authority.
    public init(
        _ request: HTTPRequest, baseURL: URL, body: Data? = nil, httpVersion: String
    ) throws(HAR.HTTPRequestError) {
        self.init(
            method: request.method.rawValue, url: try resolvedURL(of: request, against: baseURL),
            httpVersion: httpVersion, headers: harHeaders(request.headerFields), body: body)
    }
}

extension HAR.Response {
    /// Creates a response from an `HTTPResponse` and its body, as
    /// `HAR.Response.init(status:statusText:httpVersion:headers:body:)` does.
    ///
    /// `HAR.Response.statusText` is the status's `reasonPhrase`, and `HAR.Response.headers` are `headerFields` in
    /// their order, repetitions included.
    ///
    /// - Parameters:
    ///   - response: The response that was received.
    ///   - body: The body after HTTP decoding; an empty `Data` states that it was empty.
    ///   - httpVersion: For example `HTTP/1.1` or `h2`; empty when not known.
    public init(_ response: HTTPResponse, body: Data, httpVersion: String) {
        self.init(
            status: response.status.code, statusText: response.status.reasonPhrase, httpVersion: httpVersion,
            headers: harHeaders(response.headerFields), body: body)
    }
}

private func harHeaders(_ fields: HTTPFields) -> [HAR.Header] {
    fields.map { HAR.Header(name: $0.name.rawName, value: $0.value) }
}

private func resolvedURL(of request: HTTPRequest, against baseURL: URL) throws(HAR.HTTPRequestError) -> URL {
    guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else { throw .missingURL }
    let isAbsolute = request.scheme != nil || request.authority != nil
    if let scheme = request.scheme {
        components.scheme = scheme
    }
    if let authority = request.authority {
        guard let scheme = components.scheme, var origin = URLComponents(string: "\(scheme)://\(authority)"),
            origin.host != nil
        else { throw .missingURL }
        origin.percentEncodedPath = components.percentEncodedPath
        origin.percentEncodedQuery = components.percentEncodedQuery
        components = origin
    }
    if let path = request.path {
        // Parsed behind a placeholder origin, so that a leading `//` stays part of the path. `*` (the asterisk
        // form of RFC 9110 §7.1) stands for an empty path.
        let target = path == "*" ? "" : path.hasPrefix("/") || path.isEmpty ? path : "/" + path
        guard let parsed = URLComponents(string: "http://placeholder.invalid" + target) else { throw .missingURL }
        let suffix = parsed.percentEncodedPath
        if isAbsolute || path == "*" {
            components.percentEncodedPath = suffix
        } else if !suffix.isEmpty {
            var prefix = components.percentEncodedPath
            if prefix.hasSuffix("/") {
                prefix.removeLast()
            }
            components.percentEncodedPath = prefix + suffix
        }
        components.percentEncodedQuery = parsed.percentEncodedQuery
    }
    guard let url = components.url else { throw .missingURL }
    return url
}
#endif
