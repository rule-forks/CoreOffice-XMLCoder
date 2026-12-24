// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/20/17.
//

public import Foundation

open class XMLDecoder {

    public enum DateDecodingStrategy {
        case deferredToDate

        case secondsSince1970

        case millisecondsSince1970

        @available(macOS 10.12, iOS 10.0, watchOS 3.0, tvOS 10.0, *)
        case iso8601

        case formatted(DateFormatter)

        case custom((_ decoder: any Decoder) throws -> Date)

        static func keyFormatted(
            _ formatterForKey: @escaping (any CodingKey) throws -> DateFormatter?
        ) -> XMLDecoder.DateDecodingStrategy {
            return .custom { decoder -> Date in
                guard let codingKey = decoder.codingPath.last else {
                    throw DecodingError.dataCorrupted(
                        DecodingError.Context(
                            codingPath: decoder.codingPath,
                            debugDescription: "No Coding Path Found"
                        )
                    )
                }

                guard let container = try? decoder.singleValueContainer(),
                    let text = try? container.decode(String.self)
                else {
                    throw DecodingError.dataCorrupted(
                        DecodingError.Context(
                            codingPath: decoder.codingPath,
                            debugDescription: "Could not decode date text"
                        )
                    )
                }

                guard let dateFormatter = try formatterForKey(codingKey) else {
                    throw DecodingError.dataCorruptedError(
                        in: container,
                        debugDescription: "No date formatter for date text"
                    )
                }

                if let date = dateFormatter.date(from: text) {
                    return date
                }
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Cannot decode date string \(text)"
                )
            }
        }
    }

    public enum DataDecodingStrategy {
        case deferredToData

        case base64

        case custom((_ decoder: any Decoder) throws -> Data)

        static func keyFormatted(
            _ formatterForKey: @escaping (any CodingKey) throws -> Data?
        ) -> XMLDecoder.DataDecodingStrategy {
            return .custom { decoder -> Data in
                guard let codingKey = decoder.codingPath.last else {
                    throw DecodingError.dataCorrupted(
                        DecodingError.Context(
                            codingPath: decoder.codingPath,
                            debugDescription: "No Coding Path Found"
                        )
                    )
                }

                guard let container = try? decoder.singleValueContainer(),
                    let text = try? container.decode(String.self)
                else {
                    throw DecodingError.dataCorrupted(
                        DecodingError.Context(
                            codingPath: decoder.codingPath,
                            debugDescription: "Could not decode date text"
                        )
                    )
                }

                guard let data = try formatterForKey(codingKey) else {
                    throw DecodingError.dataCorruptedError(
                        in: container,
                        debugDescription: "Cannot decode data string \(text)"
                    )
                }

                return data
            }
        }
    }

    public enum NonConformingFloatDecodingStrategy {
        case `throw`

        case convertFromString(positiveInfinity: String, negativeInfinity: String, nan: String)
    }

    public enum KeyDecodingStrategy {
        case useDefaultKeys

        case convertFromSnakeCase

        case convertFromKebabCase

        case convertFromCapitalized

        case convertFromUppercase

        case custom((_ codingPath: [any CodingKey]) -> any CodingKey)

        static func _convertFromCapitalized(_ stringKey: String) -> String {
            guard !stringKey.isEmpty else {
                return stringKey
            }
            let firstLetter = stringKey.prefix(1).lowercased()
            return firstLetter + stringKey.dropFirst()
        }

        static func _convertFromUppercase(_ stringKey: String) -> String {
            _convert(stringKey.lowercased(), usingSeparator: "_")
        }

        static func _convertFromSnakeCase(_ stringKey: String) -> String {
            return _convert(stringKey, usingSeparator: "_")
        }

        static func _convertFromKebabCase(_ stringKey: String) -> String {
            return _convert(stringKey, usingSeparator: "-")
        }

        static func _convert(_ stringKey: String, usingSeparator separator: Character) -> String {
            guard !stringKey.isEmpty else {
                return stringKey
            }

            guard let firstNonSeparator = stringKey.firstIndex(where: { $0 != separator }) else {
                return stringKey
            }

            var lastNonSeparator = stringKey.index(before: stringKey.endIndex)
            while lastNonSeparator > firstNonSeparator, stringKey[lastNonSeparator] == separator {
                stringKey.formIndex(before: &lastNonSeparator)
            }

            let keyRange = firstNonSeparator...lastNonSeparator
            let leadingSeparatorRange = stringKey.startIndex..<firstNonSeparator
            let trailingSeparatorRange = stringKey.index(after: lastNonSeparator)..<stringKey.endIndex

            let components = stringKey[keyRange].split(separator: separator)
            let joinedString: String
            if components.count == 1 {
                joinedString = String(stringKey[keyRange])
            } else {
                joinedString = ([components[0].lowercased()] + components[1...].map { $0.capitalized }).joined()
            }

            let result: String
            if leadingSeparatorRange.isEmpty, trailingSeparatorRange.isEmpty {
                result = joinedString
            } else if !leadingSeparatorRange.isEmpty, !trailingSeparatorRange.isEmpty {
                result = String(stringKey[leadingSeparatorRange]) + joinedString + String(stringKey[trailingSeparatorRange])
            } else if !leadingSeparatorRange.isEmpty {
                result = String(stringKey[leadingSeparatorRange]) + joinedString
            } else {
                result = joinedString + String(stringKey[trailingSeparatorRange])
            }
            return result
        }
    }

    open var dateDecodingStrategy: DateDecodingStrategy = .secondsSince1970

    open var dataDecodingStrategy: DataDecodingStrategy = .base64

    open var nonConformingFloatDecodingStrategy: NonConformingFloatDecodingStrategy = .throw

    open var keyDecodingStrategy: KeyDecodingStrategy = .useDefaultKeys

    public enum NodeDecoding {
        case attribute
        case element
        case elementOrAttribute
    }

    open var nodeDecodingStrategy: NodeDecodingStrategy = .deferredToDecoder

    public enum NodeDecodingStrategy {
        case deferredToDecoder

        case custom((any Decodable.Type, any Decoder) -> ((any CodingKey) -> NodeDecoding))

        func nodeDecodings(
            forType codableType: any Decodable.Type,
            with decoder: any Decoder
        ) -> ((any CodingKey) -> NodeDecoding?) {
            switch self {
            case .deferredToDecoder:
                guard let dynamicType = codableType as? any DynamicNodeDecoding.Type else {
                    return { _ in nil }
                }
                return dynamicType.nodeDecoding(for:)

            case .custom(let closure):
                return closure(codableType, decoder)
            }
        }
    }

    open var userInfo: [CodingUserInfoKey: Any] = [:]

    open var errorContextLength: UInt = 0

    open var shouldProcessNamespaces: Bool = false

    open var trimValueWhitespaces: Bool

    open var removeWhitespaceElements: Bool

    struct Options {
        let dateDecodingStrategy: DateDecodingStrategy
        let dataDecodingStrategy: DataDecodingStrategy
        let nonConformingFloatDecodingStrategy: NonConformingFloatDecodingStrategy
        let keyDecodingStrategy: KeyDecodingStrategy
        let nodeDecodingStrategy: NodeDecodingStrategy
        let userInfo: [CodingUserInfoKey: Any]
    }

    var options: Options {
        return Options(
            dateDecodingStrategy: dateDecodingStrategy,
            dataDecodingStrategy: dataDecodingStrategy,
            nonConformingFloatDecodingStrategy: nonConformingFloatDecodingStrategy,
            keyDecodingStrategy: keyDecodingStrategy,
            nodeDecodingStrategy: nodeDecodingStrategy,
            userInfo: userInfo
        )
    }

    public init(trimValueWhitespaces: Bool = true, removeWhitespaceElements: Bool = false) {
        self.trimValueWhitespaces = trimValueWhitespaces
        self.removeWhitespaceElements = removeWhitespaceElements
    }

    open func decode<T: Decodable>(
        _ type: T.Type,
        from data: Data
    ) throws -> T {
        let topLevel: any Box = try XMLStackParser.parse(
            with: data,
            errorContextLength: errorContextLength,
            shouldProcessNamespaces: shouldProcessNamespaces,
            trimValueWhitespaces: trimValueWhitespaces,
            removeWhitespaceElements: removeWhitespaceElements
        )

        let decoder = XMLDecoderImplementation(
            referencing: topLevel,
            options: options,
            nodeDecodings: []
        )
        decoder.nodeDecodings = [
            options.nodeDecodingStrategy.nodeDecodings(
                forType: T.self,
                with: decoder
            )
        ]

        defer {
            _ = decoder.nodeDecodings.removeLast()
        }

        return try decoder.unbox(topLevel)
    }
}

#if canImport(Combine)
    public import protocol Combine.TopLevelDecoder
    public import protocol Combine.TopLevelEncoder
#elseif canImport(OpenCombine)
    public import protocol OpenCombine.TopLevelDecoder
    public import protocol OpenCombine.TopLevelEncoder
#endif

#if canImport(Combine) || canImport(OpenCombine)
    extension XMLDecoder: TopLevelDecoder {}
    extension XMLEncoder: TopLevelEncoder {}
#endif
