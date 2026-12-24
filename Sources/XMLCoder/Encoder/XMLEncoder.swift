// Copyright © 2017-2021 Shawn Moore and XMLCoder contributors.
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/22/17.
//

public import Foundation

open class XMLEncoder {

    public struct OutputFormatting: OptionSet, Sendable {
        public let rawValue: UInt

        public init(rawValue: UInt) {
            self.rawValue = rawValue
        }

        public static let prettyPrinted = OutputFormatting(rawValue: 1 << 0)

        public static let sortedKeys = OutputFormatting(rawValue: 1 << 1)

        public static let noEmptyElements = OutputFormatting(rawValue: 1 << 2)
    }

    public enum PrettyPrintIndentation {
        case spaces(Int)
        case tabs(Int)
    }

    public enum NodeEncoding: Sendable {
        case attribute
        case element
        case both

        public static let `default`: NodeEncoding = .element
    }

    public enum DateEncodingStrategy {
        case deferredToDate

        case secondsSince1970

        case millisecondsSince1970

        @available(macOS 10.12, iOS 10.0, watchOS 3.0, tvOS 10.0, *)
        case iso8601

        case formatted(DateFormatter)

        case custom((Date, any Encoder) throws -> ())
    }

    public enum StringEncodingStrategy {
        case deferredToString

        case cdata
    }

    public enum DataEncodingStrategy {
        case deferredToData

        case base64

        case custom((Data, any Encoder) throws -> ())
    }

    public enum NonConformingFloatEncodingStrategy {
        case `throw`

        case convertToString(positiveInfinity: String, negativeInfinity: String, nan: String)
    }

    public enum KeyEncodingStrategy {
        case useDefaultKeys

        case convertToSnakeCase

        case convertToKebabCase

        case capitalized

        case uppercased

        case lowercased

        case custom((_ codingPath: [any CodingKey]) -> any CodingKey)

        static func _convertToSnakeCase(_ stringKey: String) -> String {
            return _convert(stringKey, usingSeparator: "_")
        }

        static func _convertToKebabCase(_ stringKey: String) -> String {
            return _convert(stringKey, usingSeparator: "-")
        }

        static func _convert(_ stringKey: String, usingSeparator separator: String) -> String {
            guard !stringKey.isEmpty else {
                return stringKey
            }

            var words: [Range<String.Index>] = []
            var wordStart = stringKey.startIndex
            var searchRange = stringKey.index(after: wordStart)..<stringKey.endIndex

            while let upperCaseRange = stringKey.rangeOfCharacter(from: CharacterSet.uppercaseLetters, options: [], range: searchRange) {
                let untilUpperCase = wordStart..<upperCaseRange.lowerBound
                words.append(untilUpperCase)

                searchRange = upperCaseRange.lowerBound..<searchRange.upperBound
                guard let lowerCaseRange = stringKey.rangeOfCharacter(from: CharacterSet.lowercaseLetters, options: [], range: searchRange) else {
                    wordStart = searchRange.lowerBound
                    break
                }

                let nextCharacterAfterCapital = stringKey.index(after: upperCaseRange.lowerBound)
                if lowerCaseRange.lowerBound == nextCharacterAfterCapital {
                    wordStart = upperCaseRange.lowerBound
                } else {
                    let beforeLowerIndex = stringKey.index(before: lowerCaseRange.lowerBound)
                    words.append(upperCaseRange.lowerBound..<beforeLowerIndex)

                    wordStart = beforeLowerIndex
                }
                searchRange = lowerCaseRange.upperBound..<searchRange.upperBound
            }
            words.append(wordStart..<searchRange.upperBound)
            return words.map { range in
                stringKey[range].lowercased()
            }.joined(separator: separator)
        }

        static func _convertToCapitalized(_ stringKey: String) -> String {
            return stringKey.capitalizingFirstLetter()
        }

        static func _convertToLowercased(_ stringKey: String) -> String {
            return stringKey.lowercased()
        }

        static func _convertToUppercased(_ stringKey: String) -> String {
            return stringKey.uppercased()
        }
    }

    @available(*, deprecated, renamed: "NodeEncodingStrategy")
    public typealias NodeEncodingStrategies = NodeEncodingStrategy

    public typealias XMLNodeEncoderClosure = @Sendable (any CodingKey) -> NodeEncoding?
    public typealias XMLEncodingClosure = @Sendable (any Encodable.Type, any Encoder) -> XMLNodeEncoderClosure

    public enum NodeEncodingStrategy {
        case deferredToEncoder

        case custom(XMLEncodingClosure)

        func nodeEncodings(
            forType codableType: any Encodable.Type,
            with encoder: any Encoder
        ) -> ((any CodingKey) -> NodeEncoding?) {
            return encoderClosure(codableType, encoder)
        }

        var encoderClosure: XMLEncodingClosure {
            switch self {
            case .deferredToEncoder: return NodeEncodingStrategy.defaultEncoder
            case .custom(let closure): return closure
            }
        }

        static let defaultEncoder: XMLEncodingClosure = { codableType, _ in
            guard let dynamicType = codableType as? any DynamicNodeEncoding.Type else {
                return { _ in nil }
            }
            #if compiler(>=6.1)
                return dynamicType.nodeEncoding(for:)
            #else
                return { (@Sendable key: CodingKey) in
                    dynamicType.nodeEncoding(for: key)
                }
            #endif
        }
    }

    open var charactersEscapedInAttributes = [
        ("&", "&amp;"),
        ("<", "&lt;"),
        (">", "&gt;"),
        ("'", "&apos;"),
        ("\"", "&quot;"),
    ]

    open var charactersEscapedInElements = [
        ("&", "&amp;"),
        ("<", "&lt;"),
        (">", "&gt;"),
        ("'", "&apos;"),
        ("\"", "&quot;"),
    ]

    open var outputFormatting: OutputFormatting = []

    open var prettyPrintIndentation: PrettyPrintIndentation = .spaces(4)

    open var dateEncodingStrategy: DateEncodingStrategy = .deferredToDate

    open var dataEncodingStrategy: DataEncodingStrategy = .base64

    open var nonConformingFloatEncodingStrategy: NonConformingFloatEncodingStrategy = .throw

    open var keyEncodingStrategy: KeyEncodingStrategy = .useDefaultKeys

    open var nodeEncodingStrategy: NodeEncodingStrategy = .deferredToEncoder

    open var stringEncodingStrategy: StringEncodingStrategy = .deferredToString

    open var userInfo: [CodingUserInfoKey: Any] = [:]

    struct Options {
        let dateEncodingStrategy: DateEncodingStrategy
        let dataEncodingStrategy: DataEncodingStrategy
        let nonConformingFloatEncodingStrategy: NonConformingFloatEncodingStrategy
        let keyEncodingStrategy: KeyEncodingStrategy
        let nodeEncodingStrategy: NodeEncodingStrategy
        let stringEncodingStrategy: StringEncodingStrategy
        let userInfo: [CodingUserInfoKey: Any]
    }

    var options: Options {
        return Options(
            dateEncodingStrategy: dateEncodingStrategy,
            dataEncodingStrategy: dataEncodingStrategy,
            nonConformingFloatEncodingStrategy: nonConformingFloatEncodingStrategy,
            keyEncodingStrategy: keyEncodingStrategy,
            nodeEncodingStrategy: nodeEncodingStrategy,
            stringEncodingStrategy: stringEncodingStrategy,
            userInfo: userInfo
        )
    }

    public init() {}

    open func encode<T: Encodable>(
        _ value: T,
        withRootKey rootKey: String? = nil,
        rootAttributes: [String: String]? = nil,
        header: XMLHeader? = nil,
        doctype: XMLDocumentType? = nil
    ) throws -> Data {
        let encoder = XMLEncoderImplementation(options: options, nodeEncodings: [])
        encoder.nodeEncodings.append(options.nodeEncodingStrategy.nodeEncodings(forType: T.self, with: encoder))

        let topLevel = try encoder.box(value)
        let attributes = rootAttributes?.map(XMLCoderElement.Attribute.init) ?? []

        let elementOrNone: XMLCoderElement?

        let rootKey = rootKey ?? "\(T.self)".convert(for: keyEncodingStrategy)

        let isStringBoxCDATA = stringEncodingStrategy == .cdata

        if let keyedBox = topLevel as? KeyedBox {
            elementOrNone = XMLCoderElement(
                key: rootKey,
                isStringBoxCDATA: isStringBoxCDATA,
                box: keyedBox,
                attributes: attributes
            )
        } else if let unkeyedBox = topLevel as? UnkeyedBox {
            elementOrNone = XMLCoderElement(
                key: rootKey,
                isStringBoxCDATA: isStringBoxCDATA,
                box: unkeyedBox,
                attributes: attributes
            )
        } else if let choiceBox = topLevel as? ChoiceBox {
            elementOrNone = XMLCoderElement(
                key: rootKey,
                isStringBoxCDATA: isStringBoxCDATA,
                box: choiceBox,
                attributes: attributes
            )
        } else {
            fatalError("Unrecognized top-level element of type: \(type(of: topLevel))")
        }

        guard let element = elementOrNone else {
            throw EncodingError.invalidValue(
                value,
                EncodingError.Context(
                    codingPath: [],
                    debugDescription: "Unable to encode the given top-level value to XML."
                )
            )
        }

        let string = element.toXMLString(
            with: header,
            doctype: doctype,
            escapedCharacters: (
                elements: charactersEscapedInElements,
                attributes: charactersEscapedInAttributes
            ),
            formatting: outputFormatting,
            indentation: prettyPrintIndentation
        )
        return Data(string.utf8)
    }

    #if canImport(Combine) || canImport(OpenCombine)
        open func encode<T>(_ value: T) throws -> Data where T: Encodable {
            return try encode(value, withRootKey: nil, rootAttributes: nil, header: nil)
        }
    #endif
}

extension String {
    fileprivate func convert(for encodingStrategy: XMLEncoder.KeyEncodingStrategy) -> String {
        switch encodingStrategy {
        case .useDefaultKeys:
            return self

        case .convertToSnakeCase:
            return XMLEncoder.KeyEncodingStrategy._convertToSnakeCase(self)

        case .convertToKebabCase:
            return XMLEncoder.KeyEncodingStrategy._convertToKebabCase(self)

        case .custom:
            return self

        case .capitalized:
            return XMLEncoder.KeyEncodingStrategy._convertToCapitalized(self)

        case .uppercased:
            return XMLEncoder.KeyEncodingStrategy._convertToUppercased(self)

        case .lowercased:
            return XMLEncoder.KeyEncodingStrategy._convertToLowercased(self)
        }
    }
}
