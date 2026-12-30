#if HARKIT_SERIALIZATION
#if canImport(FoundationEssentials)
public import FoundationEssentials
#else
public import Foundation
#endif
public import Serialization
public import SerializationJSON

/// The `Serialization` trait bridges the existing HAR 1.2 `Codable` representation to
/// swift-serialization's JSON protocols.
extension HAR.Archive: JSONSerializable, JSONDeserializable {
    /// Serializes this HAR 1.2 archive using the existing `Codable` representation.
    ///
    /// Encoding errors are reported as `SerializationError` without embedding archive contents.
    public func serialize<S: JSONSerializerProtocol & ~Copyable & ~Escapable>(
        to serializer: consuming S
    ) throws(SerializationError) {
        let value: JSONPrimitive
        do {
            let encoded = try jsonData()
            value = try JSONDeserializer().deserialize(JSONPrimitive.self, from: encoded.bytes)
        } catch {
            throw .invalidValue("HAR archive could not be encoded")
        }
        try value.serialize(to: serializer)
    }

    /// Deserializes an archive through the existing `Codable` representation.
    ///
    /// Invalid HAR model values become a `DeserializationError` without embedding input contents.
    public static func deserialize<D: JSONDeserializerProtocol & ~Copyable & ~Escapable>(
        from deserializer: consuming D
    ) throws(DeserializationError) -> Self {
        let value = try deserializer.deserializeJSONPrimitive()
        do {
            let data: Data = try JSONSerializer().serialize(value) { span in
                // The data copies the valid buffer while it is borrowed.
                span.withUnsafeBytes { unsafe Data($0) }
            }
            return try Self(json: data)
        } catch {
            throw .dataCorrupted(message: "Invalid HAR archive")
        }
    }
}

extension HAR.Archive {
    /// Writes HAR 1.2 JSON through swift-serialization's JSON codec.
    ///
    /// The existing `Codable` representation is converted through a JSON value, so this method
    /// does not promise sorted keys and is not a faster replacement for ``jsonData(prettyPrinted:)``.
    public func serializationJSONData() throws -> Data {
        try JSONSerializer().serialize(self) { span in
            // The returned data owns a copy of the bytes before the serializer's buffer expires.
            span.withUnsafeBytes { unsafe Data($0) }
        }
    }

    /// Reads HAR 1.2 JSON through swift-serialization's JSON codec and the existing `Codable` model.
    ///
    /// A leading UTF-8 byte order mark is ignored, as in ``init(json:)``.
    public init(serializationJSON data: Data) throws {
        let bom: [UInt8] = [0xEF, 0xBB, 0xBF]
        let body = data.starts(with: bom) ? Data(data.dropFirst(bom.count)) : data
        self = try JSONDeserializer().deserialize(Self.self, from: body.bytes)
    }
}
#endif
