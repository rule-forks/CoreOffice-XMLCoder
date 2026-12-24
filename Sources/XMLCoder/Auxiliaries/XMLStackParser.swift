// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/14/17.
//

public import Foundation

#if canImport(FoundationXML)
    import FoundationXML
#endif

class XMLStackParser: NSObject {
    var root: XMLCoderElement?
    private var stack: [XMLCoderElement] = []
    let trimValueWhitespaces: Bool
    private let removeWhitespaceElements: Bool

    init(trimValueWhitespaces: Bool = true, removeWhitespaceElements: Bool = false) {
        self.trimValueWhitespaces = trimValueWhitespaces
        self.removeWhitespaceElements = removeWhitespaceElements
        super.init()
    }
}

extension XMLStackParser {
    func open(_ key: String, attributes: [XMLCoderElement.Attribute]) {
        stack.append(XMLCoderElement(key: key, attributes: attributes))
    }

    func close() {
        guard var element = stack.popLast() else {
            return
        }
        if trimValueWhitespaces && element.containsTextNodes {
            element.trimTextNodes()
        }

        let updatedElement = removeWhitespaceElements ? elementWithFilteredElements(element: element) : element

        withCurrentElement { currentElement in
            currentElement.append(element: updatedElement)
        }

        if stack.isEmpty {
            root = updatedElement
        }
    }

    func append(characters string: String) {
        let processedString = trimWhitespacesIfNeeded(string)
        guard processedString.count > 0, string.count != 0 else {
            return
        }

        withCurrentElement { currentElement in
            currentElement.append(string: string)
        }
    }

    func append(cdata string: String) {
        withCurrentElement { currentElement in
            currentElement.append(cdata: string)
        }
    }

    func elementWithFilteredElements(element: XMLCoderElement) -> XMLCoderElement {
        var hasWhitespaceElements = false
        var hasNonWhitespaceElements = false
        var filteredElements: [XMLCoderElement] = []
        for ele in element.elements {
            if ele.isWhitespaceWithNoElements() {
                hasWhitespaceElements = true
            } else {
                hasNonWhitespaceElements = true
                filteredElements.append(ele)
            }
        }

        if hasWhitespaceElements && hasNonWhitespaceElements {
            return XMLCoderElement(key: element.key, elements: filteredElements, attributes: element.attributes)
        }
        return element
    }

    func reset() {
        root = nil
        stack = []
    }
}

extension XMLStackParser: XMLParserDelegate {
    func parserDidStartDocument(_: XMLParser) {
        reset()
    }

    func parser(
        _: XMLParser,
        didStartElement elementName: String,
        namespaceURI _: String?,
        qualifiedName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        open(
            elementName,
            attributes: attributeDict.map { key, value in
                XMLCoderElement.Attribute(key: key, value: value)
            }
        )
    }

    func parser(
        _: XMLParser,
        didEndElement _: String,
        namespaceURI _: String?,
        qualifiedName _: String?
    ) {
        close()
    }

    func parser(_: XMLParser, foundCharacters string: String) {
        append(characters: string)
    }

    func parser(_: XMLParser, foundCDATA CDATABlock: Data) {
        guard let string = String(data: CDATABlock, encoding: .utf8) else {
            return
        }

        append(cdata: string)
    }
}

extension XMLStackParser {

    static func parse(
        with data: Data,
        errorContextLength length: UInt,
        shouldProcessNamespaces: Bool,
        trimValueWhitespaces: Bool,
        removeWhitespaceElements: Bool
    ) throws -> any Box {
        let parser = XMLStackParser(
            trimValueWhitespaces: trimValueWhitespaces,
            removeWhitespaceElements: removeWhitespaceElements
        )

        let node = try parser.parse(
            with: data,
            errorContextLength: length,
            shouldProcessNamespaces: shouldProcessNamespaces
        )

        return node.transformToBoxTree()
    }

    func parse(
        with data: Data,
        errorContextLength: UInt,
        shouldProcessNamespaces: Bool
    ) throws -> XMLCoderElement {
        if let root = read(data, shouldProcessNamespaces: shouldProcessNamespaces) {
            return root
        }
        return try readWithFoundation(data, errorContextLength: errorContextLength, shouldProcessNamespaces: shouldProcessNamespaces)
    }

    func readWithFoundation(
        _ data: Data,
        errorContextLength: UInt,
        shouldProcessNamespaces: Bool
    ) throws -> XMLCoderElement {
        let xmlParser = XMLParser(data: data)
        xmlParser.shouldProcessNamespaces = shouldProcessNamespaces
        #if canImport(FoundationXML)
            xmlParser.delegate = self
        #else
            // SAFETY: the parser does not keep its delegate alive; self outlives it, because the parser stays in this call.
            unsafe xmlParser.delegate = self
        #endif

        if xmlParser.parse(), let root {
            return root
        }

        guard let error = xmlParser.parserError else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: [],
                    debugDescription: "The given data could not be parsed into XML."
                )
            )
        }

        guard errorContextLength > 0 && xmlParser.lineNumber > 0 else {
            throw error
        }

        let string = String(data: data, encoding: .utf8) ?? ""
        let lines = string.split(separator: "\n")
        var errorPosition = 0
        let offset = Int(errorContextLength / 2)
        for i in 0..<xmlParser.lineNumber - 1 {
            errorPosition += lines[i].count
        }
        errorPosition += xmlParser.columnNumber

        var lowerBoundIndex = 0
        if errorPosition - offset > 0 {
            lowerBoundIndex = errorPosition - offset
        }

        var upperBoundIndex = string.count
        if errorPosition + offset < string.count {
            upperBoundIndex = errorPosition + offset
        }

        let lowerBound = String.Index(utf16Offset: lowerBoundIndex, in: string)
        let upperBound = String.Index(utf16Offset: upperBoundIndex, in: string)

        let context = string[lowerBound..<upperBound]

        throw DecodingError.dataCorrupted(
            DecodingError.Context(
                codingPath: [],
                debugDescription: """
                    \(error.localizedDescription) \
                    at line \(xmlParser.lineNumber), column \(xmlParser.columnNumber):
                    `\(context)`
                    """,
                underlyingError: error
            )
        )
    }

    func withCurrentElement(_ body: (inout XMLCoderElement) throws -> Void) rethrows {
        guard !stack.isEmpty else {
            return
        }
        try body(&stack[stack.count - 1])
    }

    func trimWhitespacesIfNeeded(_ string: String) -> String {
        return trimValueWhitespaces
            ? string.trimmingCharacters(in: .whitespacesAndNewlines)
            : string
    }
}
