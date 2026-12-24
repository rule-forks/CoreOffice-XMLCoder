// Copyright (c) 2018-2020 XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Vincent Esche on 11/20/18.
//

import Foundation

struct XMLUnkeyedEncodingContainer: UnkeyedEncodingContainer {

    private let encoder: XMLEncoderImplementation

    private let container: SharedBox<UnkeyedBox>

    public private(set) var codingPath: [any CodingKey]

    public var count: Int {
        return container.withShared { $0.count }
    }

    init(
        referencing encoder: XMLEncoderImplementation,
        codingPath: [any CodingKey],
        wrapping container: SharedBox<UnkeyedBox>
    ) {
        self.encoder = encoder
        self.codingPath = codingPath
        self.container = container
    }

    public mutating func encodeNil() throws {
        container.withShared { container in
            container.append(encoder.box())
        }
    }

    public mutating func encode<T: Encodable>(_ value: T) throws {
        try encode(value) { encoder, value in
            try encoder.box(value)
        }
    }

    private mutating func encode<T: Encodable>(
        _ value: T,
        encode: (XMLEncoderImplementation, T) throws -> any Box
    ) rethrows {
        encoder.codingPath.append(XMLKey(index: count))
        defer { self.encoder.codingPath.removeLast() }

        try container.withShared { container in
            container.append(try encode(encoder, value))
        }
    }

    public mutating func nestedContainer<NestedKey>(
        keyedBy _: NestedKey.Type
    ) -> KeyedEncodingContainer<NestedKey> {
        if NestedKey.self is any XMLChoiceCodingKey.Type {
            return nestedChoiceContainer(keyedBy: NestedKey.self)
        }
        return nestedKeyedContainer(keyedBy: NestedKey.self)
    }

    public mutating func nestedKeyedContainer<NestedKey>(keyedBy _: NestedKey.Type) -> KeyedEncodingContainer<NestedKey> {
        codingPath.append(XMLKey(index: count))
        defer { self.codingPath.removeLast() }

        let sharedKeyed = SharedBox(KeyedBox())
        self.container.withShared { container in
            container.append(sharedKeyed)
        }

        let container = XMLKeyedEncodingContainer<NestedKey>(
            referencing: encoder,
            codingPath: codingPath,
            wrapping: sharedKeyed
        )
        return KeyedEncodingContainer(container)
    }

    public mutating func nestedChoiceContainer<NestedKey>(keyedBy _: NestedKey.Type) -> KeyedEncodingContainer<NestedKey> {
        codingPath.append(XMLKey(index: count))
        defer { self.codingPath.removeLast() }

        let sharedChoice = SharedBox(ChoiceBox())
        self.container.withShared { container in
            container.append(sharedChoice)
        }

        let container = XMLChoiceEncodingContainer<NestedKey>(
            referencing: encoder,
            codingPath: codingPath,
            wrapping: sharedChoice
        )
        return KeyedEncodingContainer(container)
    }

    public mutating func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer {
        codingPath.append(XMLKey(index: count))
        defer { self.codingPath.removeLast() }

        let sharedUnkeyed = SharedBox(UnkeyedBox())
        container.withShared { container in
            container.append(sharedUnkeyed)
        }

        return XMLUnkeyedEncodingContainer(
            referencing: encoder,
            codingPath: codingPath,
            wrapping: sharedUnkeyed
        )
    }

    public mutating func superEncoder() -> any Encoder {
        return XMLReferencingEncoder(
            referencing: encoder,
            at: count,
            wrapping: container
        )
    }
}
