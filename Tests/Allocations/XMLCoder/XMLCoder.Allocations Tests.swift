#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import Testing
    import XMLCoder

    // The containers and the two coders behind `any Decoder` and `any Encoder` are internal, so
    // each call below takes them from a decode or an encode, as a user's `Codable` type does.

    private enum Key: String, CodingKey {
        case a, b, c
    }

    private enum Choice: String, XMLChoiceCodingKey {
        case a
    }

    private struct Keeper: Decodable {
        let decoder: any Decoder

        init(from decoder: any Decoder) {
            self.decoder = decoder
        }
    }

    // The choice container comes only from an element of a list.
    private struct ChoiceKeeper: Decodable {
        let container: KeyedDecodingContainer<Choice>

        init(from decoder: any Decoder) throws {
            container = try decoder.container(keyedBy: Choice.self)
        }
    }

    // A value is encoded into an encoder once, so an encoding call is counted with the encoding of
    // a value that makes it. The original is counted with the same calls.
    private struct Once: Encodable {
        let body: (any Encoder) throws -> Void

        func encode(to encoder: any Encoder) throws {
            try body(encoder)
        }
    }

    private struct Root<Value: Encodable>: Encodable {
        let a: Value
    }

    // The keyed containers decode only while the decoder runs, so such a call is counted with the
    // decoding of a value that makes it.
    private struct Keyed: Decodable {
        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: Key.self)
            Benchmark.consume(try container.decode(Int.self, forKey: .a))
        }
    }

    private struct Chosen: Decodable {
        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: Choice.self)
            Benchmark.consume(try container.decode([String: Int].self, forKey: .a))
        }
    }

    private struct Pair: Encodable {
        let a: Int
    }

    private struct Names: DynamicNodeEncoding {
        let a: Int

        static func nodeEncoding(for key: any CodingKey) -> XMLEncoder.NodeEncoding {
            .element
        }
    }

    private struct Collected: Collection, DynamicNodeEncoding {
        var startIndex: Int { 0 }
        var endIndex: Int { 0 }

        subscript(position: Int) -> Names {
            Names(a: position)
        }

        func index(after index: Int) -> Int {
            index + 1
        }
    }

    extension Allocations {
        private static func decoder(of document: String) throws -> any Decoder {
            try XMLDecoder().decode(Keeper.self, from: Data(document.utf8)).decoder
        }

        private static func single(of text: String) throws -> any SingleValueDecodingContainer {
            try decoder(of: "<r>\(text)</r>").singleValueContainer()
        }

        private static func keyed() throws -> KeyedDecodingContainer<Key> {
            try decoder(of: "<r><a>1</a><b><a>1</a></b></r>").container(keyedBy: Key.self)
        }

        private static func choice() throws -> KeyedDecodingContainer<Choice> {
            let data = Data("<r><a><a>1</a></a></r>".utf8)
            guard let keeper = try XMLDecoder().decode([ChoiceKeeper].self, from: data).first else {
                preconditionFailure("the probe list is empty")
            }
            return keeper.container
        }

        // MARK: - The decoder

        @Test func `XMLDecoder.decode(_:from:)`() {
            let data = Data("<r><a>1</a></r>".utf8)
            let decoder = XMLDecoder()
            Self.record("XMLDecoder.decode(_:from:)", expected: 0) {
                do {
                    Benchmark.consume(try decoder.decode([String: Int].self, from: data))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.container(keyedBy:)`() throws {
            let decoder = try Self.decoder(of: "<r><a>1</a></r>")
            Self.record("XMLDecoderImplementation.container(keyedBy:)", expected: 0) {
                do {
                    Benchmark.consume(try decoder.container(keyedBy: Key.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.unkeyedContainer()`() throws {
            let decoder = try Self.decoder(of: "<r><a>1</a></r>")
            Self.record("XMLDecoderImplementation.unkeyedContainer()", expected: 0) {
                do {
                    Benchmark.consume(try decoder.unkeyedContainer())
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.singleValueContainer()`() throws {
            let decoder = try Self.decoder(of: "<r>1</r>")
            Self.record("XMLDecoderImplementation.singleValueContainer()", expected: 0) {
                do {
                    Benchmark.consume(try decoder.singleValueContainer())
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.userInfo`() throws {
            let decoder = try Self.decoder(of: "<r>1</r>")
            Self.record("XMLDecoderImplementation.userInfo", expected: 0) {
                Benchmark.consume(decoder.userInfo)
            }
        }

        @Test func `XMLDecoderImplementation.decodeNil()`() throws {
            let container = try Self.single(of: "1")
            Self.record("XMLDecoderImplementation.decodeNil()", expected: 0) {
                Benchmark.consume(container.decodeNil())
            }
        }

        @Test func `XMLDecoderImplementation.decode(_: Bool.Type)`() throws {
            let container = try Self.single(of: "true")
            Self.record("XMLDecoderImplementation.decode(_: Bool.Type)", expected: 0) {
                do {
                    Benchmark.consume(try container.decode(Bool.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_: Decimal.Type)`() throws {
            let container = try Self.single(of: "1.5")
            Self.record("XMLDecoderImplementation.decode(_: Decimal.Type)", expected: 0) {
                do {
                    Benchmark.consume(try container.decode(Decimal.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_: Double.Type)`() throws {
            let container = try Self.single(of: "1.5")
            Self.record("XMLDecoderImplementation.decode(_: Double.Type)", expected: 0) {
                do {
                    Benchmark.consume(try container.decode(Double.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_: Float.Type)`() throws {
            let container = try Self.single(of: "1.5")
            Self.record("XMLDecoderImplementation.decode(_: Float.Type)", expected: 0) {
                do {
                    Benchmark.consume(try container.decode(Float.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_: String.Type)`() throws {
            let container = try Self.single(of: "text")
            Self.record("XMLDecoderImplementation.decode(_: String.Type)", expected: 0) {
                do {
                    Benchmark.consume(try container.decode(String.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_:) of a signed integer`() throws {
            let container = try Self.single(of: "1")
            Self.record(
                "XMLDecoderImplementation.decode(_: T.Type) where T: BinaryInteger & SignedInteger & Decodable",
                expected: 0
            ) {
                do {
                    Benchmark.consume(try container.decode(Int.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_:) of an unsigned integer`() throws {
            let container = try Self.single(of: "1")
            Self.record(
                "XMLDecoderImplementation.decode(_: T.Type) where T: BinaryInteger & UnsignedInteger & Decodable",
                expected: 0
            ) {
                do {
                    Benchmark.consume(try container.decode(UInt.self))
                } catch {}
            }
        }

        @Test func `XMLDecoderImplementation.decode(_:) of a Decodable`() throws {
            let container = try Self.single(of: "1")
            Self.record("XMLDecoderImplementation.decode(_: T.Type) where T: Decodable", expected: 0) {
                do {
                    Benchmark.consume(try container.decode(Int?.self))
                } catch {}
            }
        }

        // MARK: - The keyed decoding container

        @Test func `XMLKeyedDecodingContainer.allKeys`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.allKeys", expected: 0) {
                Benchmark.consume(container.allKeys)
            }
        }

        @Test func `XMLKeyedDecodingContainer.contains(_:)`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.contains(_:)", expected: 0) {
                Benchmark.consume(container.contains(.a))
            }
        }

        @Test func `XMLKeyedDecodingContainer.decode(_:forKey:)`() {
            let data = Data("<r><a>1</a></r>".utf8)
            let decoder = XMLDecoder()
            Self.record("XMLKeyedDecodingContainer.decode(_:forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try decoder.decode(Keyed.self, from: data))
                } catch {}
            }
        }

        @Test func `XMLKeyedDecodingContainer.decodeNil(forKey:)`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.decodeNil(forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.decodeNil(forKey: .a))
                } catch {}
            }
        }

        @Test func `XMLKeyedDecodingContainer.nestedContainer(keyedBy:forKey:)`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.nestedContainer(keyedBy:forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.nestedContainer(keyedBy: Key.self, forKey: .b))
                } catch {}
            }
        }

        @Test func `XMLKeyedDecodingContainer.nestedUnkeyedContainer(forKey:)`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.nestedUnkeyedContainer(forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.nestedUnkeyedContainer(forKey: .a))
                } catch {}
            }
        }

        @Test func `XMLKeyedDecodingContainer.superDecoder()`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.superDecoder()", expected: 0) {
                do {
                    Benchmark.consume(try container.superDecoder())
                } catch {}
            }
        }

        @Test func `XMLKeyedDecodingContainer.superDecoder(forKey:)`() throws {
            let container = try Self.keyed()
            Self.record("XMLKeyedDecodingContainer.superDecoder(forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.superDecoder(forKey: .a))
                } catch {}
            }
        }

        // MARK: - The choice decoding container

        @Test func `XMLChoiceDecodingContainer.allKeys`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.allKeys", expected: 0) {
                Benchmark.consume(container.allKeys)
            }
        }

        @Test func `XMLChoiceDecodingContainer.contains(_:)`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.contains(_:)", expected: 0) {
                Benchmark.consume(container.contains(.a))
            }
        }

        @Test func `XMLChoiceDecodingContainer.decode(_:forKey:)`() {
            let data = Data("<r><a><a>1</a></a></r>".utf8)
            let decoder = XMLDecoder()
            Self.record("XMLChoiceDecodingContainer.decode(_:forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try decoder.decode([Chosen].self, from: data))
                } catch {}
            }
        }

        @Test func `XMLChoiceDecodingContainer.decodeNil(forKey:)`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.decodeNil(forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.decodeNil(forKey: .a))
                } catch {}
            }
        }

        @Test func `XMLChoiceDecodingContainer.nestedContainer(keyedBy:forKey:)`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.nestedContainer(keyedBy:forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.nestedContainer(keyedBy: Key.self, forKey: .a))
                } catch {}
            }
        }

        @Test func `XMLChoiceDecodingContainer.nestedUnkeyedContainer(forKey:)`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.nestedUnkeyedContainer(forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.nestedUnkeyedContainer(forKey: .a))
                } catch {}
            }
        }

        @Test func `XMLChoiceDecodingContainer.superDecoder()`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.superDecoder()", expected: 0) {
                do {
                    Benchmark.consume(try container.superDecoder())
                } catch {}
            }
        }

        @Test func `XMLChoiceDecodingContainer.superDecoder(forKey:)`() throws {
            let container = try Self.choice()
            Self.record("XMLChoiceDecodingContainer.superDecoder(forKey:)", expected: 0) {
                do {
                    Benchmark.consume(try container.superDecoder(forKey: .a))
                } catch {}
            }
        }

        // MARK: - The encoder

        @Test func `XMLEncoder.encode(_:withRootKey:rootAttributes:header:doctype:)`() {
            let encoder = XMLEncoder()
            Self.record("XMLEncoder.encode(_:withRootKey:rootAttributes:header:doctype:)", expected: 0) {
                do {
                    Benchmark.consume(try encoder.encode(Pair(a: 1), withRootKey: "r"))
                } catch {}
            }
        }

        private static func encoding(as name: String, _ body: @escaping (any Encoder) throws -> Void) {
            let encoder = XMLEncoder()
            let value = Root(a: Once(body: body))
            record(name, expected: 0) {
                do {
                    Benchmark.consume(try encoder.encode(value, withRootKey: "r"))
                } catch {}
            }
        }

        private static func single(
            as name: String,
            _ body: @escaping (inout any SingleValueEncodingContainer) throws -> Void
        ) {
            encoding(as: name) { encoder in
                var container = encoder.singleValueContainer()
                try body(&container)
            }
        }

        @Test func `XMLEncoderImplementation.encodeNil()`() {
            Self.single(as: "XMLEncoderImplementation.encodeNil()") { container in
                try container.encodeNil()
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Bool)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Bool)") { container in
                try container.encode(true)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Double)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Double)") { container in
                try container.encode(1.5 as Double)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Float)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Float)") { container in
                try container.encode(1.5 as Float)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: String)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: String)") { container in
                try container.encode("text")
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: T)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: T)") { container in
                try container.encode(Pair(a: 1))
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Int)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Int)") { container in
                try container.encode(1 as Int)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Int8)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Int8)") { container in
                try container.encode(1 as Int8)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Int16)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Int16)") { container in
                try container.encode(1 as Int16)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Int32)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Int32)") { container in
                try container.encode(1 as Int32)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: Int64)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: Int64)") { container in
                try container.encode(1 as Int64)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: UInt)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: UInt)") { container in
                try container.encode(1 as UInt)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: UInt8)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: UInt8)") { container in
                try container.encode(1 as UInt8)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: UInt16)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: UInt16)") { container in
                try container.encode(1 as UInt16)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: UInt32)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: UInt32)") { container in
                try container.encode(1 as UInt32)
            }
        }

        @Test func `XMLEncoderImplementation.encode(_: UInt64)`() {
            Self.single(as: "XMLEncoderImplementation.encode(_: UInt64)") { container in
                try container.encode(1 as UInt64)
            }
        }

        // MARK: - The property wrappers

        private static func wrapped<Value: Decodable>(_ type: Value.Type, as name: String) throws {
            let decoder = try decoder(of: "<r>1</r>")
            record(name, expected: 0) {
                do {
                    Benchmark.consume(try Value(from: decoder))
                } catch {}
            }
        }

        @Test func `Attribute.init(from:)`() throws {
            try Self.wrapped(Attribute<Int>.self, as: "Attribute.init(from:)")
        }

        @Test func `Element.init(from:)`() throws {
            try Self.wrapped(Element<Int>.self, as: "Element.init(from:)")
        }

        @Test func `ElementAndAttribute.init(from:)`() throws {
            try Self.wrapped(ElementAndAttribute<Int>.self, as: "ElementAndAttribute.init(from:)")
        }

        @Test func `Attribute.encode(to:)`() {
            let value = Attribute<Int>(1)
            Self.encoding(as: "Attribute.encode(to:)") { try value.encode(to: $0) }
        }

        @Test func `Element.encode(to:)`() {
            let value = Element<Int>(1)
            Self.encoding(as: "Element.encode(to:)") { try value.encode(to: $0) }
        }

        @Test func `ElementAndAttribute.encode(to:)`() {
            let value = ElementAndAttribute<Int>(1)
            Self.encoding(as: "ElementAndAttribute.encode(to:)") { try value.encode(to: $0) }
        }

        @Test func `Attribute.init(booleanLiteral:)`() {
            Self.record("Attribute.init(booleanLiteral:)", expected: 0) {
                Benchmark.consume(Attribute<Bool>(booleanLiteral: true))
            }
        }

        @Test func `Attribute.init(stringLiteral:)`() {
            Self.record("Attribute.init(stringLiteral:)", expected: 0) {
                Benchmark.consume(Attribute<String>(stringLiteral: "a"))
            }
        }

        @Test func `Attribute.init(unicodeScalarLiteral:)`() {
            Self.record("Attribute.init(unicodeScalarLiteral:)", expected: 0) {
                Benchmark.consume(Attribute<String>(unicodeScalarLiteral: "a"))
            }
        }

        @Test func `Attribute.init(extendedGraphemeClusterLiteral:)`() {
            Self.record("Attribute.init(extendedGraphemeClusterLiteral:)", expected: 0) {
                Benchmark.consume(Attribute<String>(extendedGraphemeClusterLiteral: "a"))
            }
        }

        @Test func `Attribute.init(nilLiteral:)`() {
            Self.record("Attribute.init(nilLiteral:)", expected: 0) {
                Benchmark.consume(Attribute<Int?>(nilLiteral: ()))
            }
        }

        // MARK: - The node encodings

        @Test func `DynamicNodeEncoding.nodeEncoding(for:)`() {
            Self.record("DynamicNodeEncoding.nodeEncoding(for:)", expected: 0) {
                Benchmark.consume(Collected.nodeEncoding(for: Key.a))
            }
        }

        @Test func `Array.nodeEncoding(for:)`() {
            Self.record("Array.nodeEncoding(for:)", expected: 0) {
                Benchmark.consume([Names].nodeEncoding(for: Key.a))
            }
        }
    }
#endif
