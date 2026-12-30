#if HARKIT_SERIALIZATION
import HARKit
import Serialization
import SerializationJSON
import Testing

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// HAR 1.2 JSON interoperability with swift-serialization.
@Suite("Swift Serialization")
struct SerializationTests {
    @Test func roundTripsAndInteroperatesWithFoundation() throws {
        let entry = try makeEntry()
        let archive = HAR.Archive(log: HAR.Log(creator: HAR.Creator(name: "test", version: "1"), entries: [entry]))
        let canonical = try HAR.Archive(json: archive.jsonData())

        let serialized = try archive.serializationJSONData()
        let decoded = try HAR.Archive(serializationJSON: serialized)

        #expect(decoded == canonical)
        #expect(try HAR.Archive(json: serialized) == canonical)
        #expect(try HAR.Archive(serializationJSON: archive.jsonData()) == canonical)
    }

    @Test func handlesByteOrderMarkAndRejectsInvalidInput() throws {
        let archive = HAR.Archive(log: HAR.Log(creator: HAR.Creator(name: "test", version: "1"), entries: []))
        let input = Data([0xEF, 0xBB, 0xBF]) + (try archive.jsonData())

        #expect(try HAR.Archive(serializationJSON: input) == archive)
        #expect(throws: (any Error).self) {
            try HAR.Archive(serializationJSON: Data(#"{"log":false}"#.utf8))
        }
        #expect(throws: (any Error).self) {
            try HAR.Archive(serializationJSON: Data("{".utf8))
        }
    }

    @Test func preservesNullCacheAndPostData() throws {
        var entry = try makeEntry()
        entry.cache = HAR.Cache(beforeRequest: .noEntry)
        entry.request.postData = HAR.PostData(mimeType: "text/plain", payload: .text("hello 🌍"))
        let archive = HAR.Archive(log: HAR.Log(creator: HAR.Creator(name: "test", version: "1"), entries: [entry]))
        let canonical = try HAR.Archive(json: archive.jsonData())

        let serialized = try archive.serializationJSONData()
        let decoded = try HAR.Archive(serializationJSON: serialized)

        #expect(decoded == canonical)
        #expect(decoded.log.entries.first?.cache.beforeRequest == .noEntry)
        #expect(decoded.log.entries.first?.request.postData?.payload == .text("hello 🌍"))
    }

    @Test func conformsToSwiftSerializationProtocols() throws {
        let archive = HAR.Archive(log: HAR.Log(creator: HAR.Creator(name: "test", version: "1"), entries: []))
        let bytes: [UInt8] = try JSONSerializer().serialize(archive) { span in
            span.withUnsafeBytes { unsafe Array($0) }
        }
        let decoded = try JSONDeserializer().deserialize(HAR.Archive.self, from: bytes.span.bytes)

        #expect(decoded == archive)
    }

    @Test func nonFiniteValuesThrowInsteadOfTrapping() throws {
        let page = HAR.Page(
            startedDateTime: exampleDate, id: "page", title: "",
            pageTimings: HAR.PageTimings(onLoad: .infinity))
        let archive = HAR.Archive(
            log: HAR.Log(creator: HAR.Creator(name: "test", version: "1"), pages: [page], entries: []))

        #expect(throws: SerializationError.self) {
            try archive.serializationJSONData()
        }
    }
}
#endif
