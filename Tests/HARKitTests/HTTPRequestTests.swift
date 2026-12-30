#if HARKIT_HTTPREQUEST
import Foundation
import HARKit
import HTTPTypes
import Testing

@Suite("HTTPRequest")
struct HTTPRequestTests {
    @Test func convertsMethodURLHeadersAndBody() throws {
        // Given: a repeated field, to check that order and repetitions survive.
        var fields = HTTPFields()
        fields.append(HTTPField(name: .contentType, value: "application/json"))
        fields.append(HTTPField(name: .cookie, value: "session=abc"))
        fields.append(HTTPField(name: .accept, value: "text/html"))
        fields.append(HTTPField(name: .accept, value: "application/json"))
        let httpRequest = HTTPRequest(
            method: .post, scheme: "https", authority: "example.com", path: "/pets?limit=2", headerFields: fields)

        // When
        let request = try HAR.Request(
            httpRequest, baseURL: try #require(URL(string: "https://unused.example")),
            body: Data(#"{"name":"Rex"}"#.utf8), httpVersion: "h2")

        // Then
        #expect(request.method == "POST")
        #expect(request.url == "https://example.com/pets?limit=2")
        #expect(request.httpVersion == "h2")
        #expect(request.headers.map(\.name) == ["Content-Type", "Cookie", "Accept", "Accept"])
        #expect(request.queryString == [HAR.QueryParameter(name: "limit", value: "2")])
        #expect(request.cookies == [HAR.Cookie(name: "session", value: "abc")])
        #expect(request.postData?.payload == .text(#"{"name":"Rex"}"#))
        #expect(request.bodySize == 14)
    }

    @Test(
        arguments: [
            // A relative path is appended to the base path, replacing the base query.
            ("https://api.example.com/v1?key=1", nil, nil, "/users", "https://api.example.com/v1/users"),
            ("https://api.example.com/v1/", nil, nil, "users?a=b%20c", "https://api.example.com/v1/users?a=b%20c"),
            ("https://api.example.com", nil, nil, "/users", "https://api.example.com/users"),
            ("https://api.example.com/v1?key=1", nil, nil, nil, "https://api.example.com/v1?key=1"),
            // `//` at the start of a path is part of the path, not an authority.
            ("https://api.example.com", nil, nil, "//double", "https://api.example.com//double"),
            // RFC 9110 §7.1: the asterisk form has an empty path.
            ("https://api.example.com/v1", nil, nil, "*", "https://api.example.com"),
            // An authority or scheme makes the path absolute.
            ("https://api.example.com/v1", nil, "other.example:8443", "/x", "https://other.example:8443/x"),
            ("https://api.example.com/v1", "http", nil, "/x", "http://api.example.com/x"),
            ("https://api.example.com/v1", nil, "[::1]:8080", "/x", "https://[::1]:8080/x"),
        ] as [(String, String?, String?, String?, String)])
    func resolvesTheURL(base: String, scheme: String?, authority: String?, path: String?, expected: String) throws {
        // Given
        let httpRequest = HTTPRequest(method: .get, scheme: scheme, authority: authority, path: path)

        // When
        let request = try HAR.Request(httpRequest, baseURL: try #require(URL(string: base)), httpVersion: "")

        // Then
        #expect(request.url == expected)
        #expect(request.bodySize == 0)
    }

    @Test func unusableAuthorityCannotBeConverted() throws {
        // Given
        let httpRequest = HTTPRequest(method: .get, scheme: "https", authority: "bad host:port", path: "/")
        let baseURL = try #require(URL(string: "https://example.com"))

        // Then
        #expect(throws: HAR.HTTPRequestError.missingURL) {
            try HAR.Request(httpRequest, baseURL: baseURL, httpVersion: "")
        }
    }
}

@Suite("HTTPResponse")
struct HTTPResponseTests {
    @Test func convertsStatusHeadersAndBody() {
        // Given: repeated Set-Cookie fields stay separate.
        var fields = HTTPFields()
        fields.append(HTTPField(name: .contentType, value: "application/json"))
        fields.append(HTTPField(name: .setCookie, value: "a=1"))
        fields.append(HTTPField(name: .setCookie, value: "b=2; Secure"))
        fields.append(HTTPField(name: .location, value: "/pets/42"))
        let httpResponse = HTTPResponse(status: .created, headerFields: fields)

        // When
        let response = HAR.Response(httpResponse, body: Data(#"{"id":42}"#.utf8), httpVersion: "h2")

        // Then
        #expect(response.status == 201)
        #expect(response.statusText == "Created")
        #expect(response.httpVersion == "h2")
        #expect(response.headers.map(\.name) == ["Content-Type", "Set-Cookie", "Set-Cookie", "Location"])
        #expect(response.cookies.map(\.name) == ["a", "b"])
        #expect(response.redirectURL == "/pets/42")
        #expect(response.content == HAR.Content(size: 9, mimeType: "application/json", text: #"{"id":42}"#))
        #expect(response.bodySize == 9)
    }
}

/// The README's "From HTTPTypes" snippet.
@Suite("README examples (HTTPTypes)")
struct HTTPTypesReadmeTests {
    @Test func buildsAnEntry() throws {
        let requestStart = Date(timeIntervalSince1970: 0)
        let httpRequest = HTTPRequest(method: .get, scheme: nil, authority: nil, path: "/pets?limit=10")
        let httpResponse = HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"])
        let entry = HAR.Entry(
            startedDateTime: requestStart,
            request: try HAR.Request(
                httpRequest, baseURL: try #require(URL(string: "https://api.example.com/v1")), httpVersion: "HTTP/1.1"),
            response: HAR.Response(httpResponse, body: Data("[]".utf8), httpVersion: "HTTP/1.1"),
            timings: try HAR.Timings(send: 1.2, wait: 85.4, receive: 3.1)
        )

        #expect(entry.request.url == "https://api.example.com/v1/pets?limit=10")
        #expect(entry.response.statusText == "OK")
    }
}
#endif
