// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/22/17.
//

import Foundation

class XMLEncoderImplementation: Encoder {

    var storage: XMLEncodingStorage

    let options: XMLEncoder.Options

    public var codingPath: [any CodingKey]

    public var nodeEncodings: [(any CodingKey) -> XMLEncoder.NodeEncoding?]

    public var userInfo: [CodingUserInfoKey: Any] {
        return options.userInfo
    }

    init(
        options: XMLEncoder.Options,
        nodeEncodings: [(any CodingKey) -> XMLEncoder.NodeEncoding?],
        codingPath: [any CodingKey] = []
    ) {
        self.options = options
        storage = XMLEncodingStorage()
        self.codingPath = codingPath
        self.nodeEncodings = nodeEncodings
    }

    var canEncodeNewValue: Bool {
        return storage.count == codingPath.count
    }

    public func container<Key>(keyedBy _: Key.Type) -> KeyedEncodingContainer<Key> {
        guard canEncodeNewValue else {
            return mergeWithExistingKeyedContainer(keyedBy: Key.self)
        }
        if Key.self is any XMLChoiceCodingKey.Type {
            return choiceContainer(keyedBy: Key.self)
        }
        return keyedContainer(keyedBy: Key.self)
    }

    public func unkeyedContainer() -> any UnkeyedEncodingContainer {
        let topContainer: SharedBox<UnkeyedBox>
        if canEncodeNewValue {
            topContainer = storage.pushUnkeyedContainer()
        } else {
            guard let container = storage.lastContainer as? SharedBox<UnkeyedBox> else {
                preconditionFailure(
                    """
                    Attempt to push new unkeyed encoding container when already previously encoded \
                    at this path.
                    """
                )
            }

            topContainer = container
        }

        return XMLUnkeyedEncodingContainer(referencing: self, codingPath: codingPath, wrapping: topContainer)
    }

    public func singleValueContainer() -> any SingleValueEncodingContainer {
        return self
    }

    private func keyedContainer<Key>(keyedBy _: Key.Type) -> KeyedEncodingContainer<Key> {
        let container = XMLKeyedEncodingContainer<Key>(
            referencing: self,
            codingPath: codingPath,
            wrapping: storage.pushKeyedContainer()
        )
        return KeyedEncodingContainer(container)
    }

    private func choiceContainer<Key>(keyedBy _: Key.Type) -> KeyedEncodingContainer<Key> {
        let container = XMLChoiceEncodingContainer<Key>(
            referencing: self,
            codingPath: codingPath,
            wrapping: storage.pushChoiceContainer()
        )
        return KeyedEncodingContainer(container)
    }

    private func mergeWithExistingKeyedContainer<Key>(keyedBy _: Key.Type) -> KeyedEncodingContainer<Key> {
        switch storage.lastContainer {
        case let keyed as SharedBox<KeyedBox>:
            let container = XMLKeyedEncodingContainer<Key>(
                referencing: self,
                codingPath: codingPath,
                wrapping: keyed
            )
            return KeyedEncodingContainer(container)

        case let choice as SharedBox<ChoiceBox>:
            _ = storage.popContainer()
            let keyed = KeyedBox(
                elements: KeyedBox.Elements([choice.withShared { ($0.key, $0.element) }]),
                attributes: []
            )
            let container = XMLKeyedEncodingContainer<Key>(
                referencing: self,
                codingPath: codingPath,
                wrapping: storage.pushKeyedContainer(keyed)
            )
            return KeyedEncodingContainer(container)

        default:
            preconditionFailure(
                """
                No existing keyed encoding container to merge with.
                """
            )
        }
    }
}

extension XMLEncoderImplementation {
    func box() -> any SimpleBox {
        return NullBox()
    }

    func box(_ value: Bool) -> any SimpleBox {
        return BoolBox(value)
    }

    func box(_ value: Decimal) -> any SimpleBox {
        return DecimalBox(value)
    }

    func box<T: BinaryInteger & SignedInteger & Encodable>(_ value: T) -> any SimpleBox {
        return IntBox(value)
    }

    func box<T: BinaryInteger & UnsignedInteger & Encodable>(_ value: T) -> any SimpleBox {
        return UIntBox(value)
    }

    func box(_ value: Float) throws -> any SimpleBox {
        return try box(value, FloatBox.self)
    }

    func box(_ value: Double) throws -> any SimpleBox {
        return try box(value, DoubleBox.self)
    }

    func box<T: BinaryFloatingPoint & Encodable, B: ValueBox>(
        _ value: T,
        _: B.Type
    ) throws -> any SimpleBox where B.Unboxed == T {
        guard value.isInfinite || value.isNaN else {
            return B(value)
        }
        guard
            case .convertToString(
                positiveInfinity: let posInfString,
                negativeInfinity: let negInfString,
                nan: let nanString
            ) = options.nonConformingFloatEncodingStrategy
        else {
            throw EncodingError._invalidFloatingPointValue(value, at: codingPath)
        }
        if value == T.infinity {
            return StringBox(posInfString)
        } else if value == -T.infinity {
            return StringBox(negInfString)
        } else {
            return StringBox(nanString)
        }
    }

    func box(_ value: String) -> any SimpleBox {
        return StringBox(value)
    }

    func box(_ value: Date) throws -> any Box {
        switch options.dateEncodingStrategy {
        case .deferredToDate:
            try value.encode(to: self)
            return storage.popContainer()

        case .secondsSince1970:
            return DateBox(value, format: .secondsSince1970)

        case .millisecondsSince1970:
            return DateBox(value, format: .millisecondsSince1970)

        case .iso8601:
            return DateBox(value, format: .iso8601)

        case .formatted(let formatter):
            return DateBox(value, format: .formatter(formatter))

        case .custom(let closure):
            let depth = storage.count
            try closure(value, self)

            guard storage.count > depth else {
                return KeyedBox()
            }

            return storage.popContainer()
        }
    }

    func box(_ value: Data) throws -> any Box {
        switch options.dataEncodingStrategy {
        case .deferredToData:
            try value.encode(to: self)
            return storage.popContainer()

        case .base64:
            return DataBox(value, format: .base64)

        case .custom(let closure):
            let depth = storage.count
            try closure(value, self)

            guard storage.count > depth else {
                return KeyedBox()
            }

            return storage.popContainer()
        }
    }

    func box(_ value: URL) -> any SimpleBox {
        return URLBox(value)
    }

    func box<T: Encodable>(_ value: T) throws -> any Box {
        if T.self == Date.self || T.self == NSDate.self,
            let value = value as? Date
        {
            return try box(value)
        } else if T.self == Data.self || T.self == NSData.self,
            let value = value as? Data
        {
            return try box(value)
        } else if T.self == URL.self || T.self == NSURL.self,
            let value = value as? URL
        {
            return box(value)
        } else if T.self == Decimal.self || T.self == NSDecimalNumber.self,
            let value = value as? Decimal
        {
            return box(value)
        }

        let depth = storage.count
        try value.encode(to: self)

        guard storage.count > depth else {
            return KeyedBox()
        }

        let lastContainer = storage.popContainer()

        guard let sharedBox = lastContainer as? any TypeErasedSharedBoxProtocol else {
            return lastContainer
        }

        return sharedBox.typeErasedUnbox()
    }
}
