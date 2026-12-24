import Foundation
import W3C_XML

extension XMLStackParser {
    func read(_ data: Data, shouldProcessNamespaces: Bool) -> XMLCoderElement? {
        guard
            !FoundationText.differs(in: data, trims: trimValueWhitespaces),
            let document = try? W3C.XML.Document(data, depth: 256),
            document.doctype?.internalSubset == nil,
            append(document.root, in: W3C.XML.Namespace.Scope(), shouldProcessNamespaces: shouldProcessNamespaces)
        else {
            reset()
            return nil
        }
        return root
    }

    private func append(
        _ element: W3C.XML.Element,
        in outer: W3C.XML.Namespace.Scope,
        shouldProcessNamespaces: Bool
    ) -> Bool {
        let scope = outer.entering(element)
        guard Self.isBound(element, in: scope) else { return false }

        var attributes = element.attributes.map {
            XMLCoderElement.Attribute(key: $0.name.qualified, value: $0.value)
        }
        if !shouldProcessNamespaces {
            attributes += element.namespaces.map {
                XMLCoderElement.Attribute(key: $0.prefix.map { "xmlns:\($0)" } ?? "xmlns", value: $0.uri?.value ?? "")
            }
        }

        open(shouldProcessNamespaces ? element.name.local : element.name.qualified, attributes: attributes)
        for content in element.content {
            switch content {
            case .element(let child):
                guard append(child, in: scope, shouldProcessNamespaces: shouldProcessNamespaces) else { return false }

            case .text(let text):
                append(characters: text)

            case .cdata(let text):
                append(cdata: text)

            case .comment, .instruction:
                break
            }
        }
        close()
        return true
    }

    private static func isBound(_ element: W3C.XML.Element, in scope: W3C.XML.Namespace.Scope) -> Bool {
        let prefixed = element.attributes.filter { $0.name.prefix != nil }
        return Set(prefixed.map(\.name.local)).count == prefixed.count
            && element.namespaces.allSatisfy { $0.prefix == nil || $0.uri != nil && $0.prefix != "" }
            && ([element.name] + prefixed.map(\.name)).allSatisfy { name in
                guard let prefix = name.prefix else { return true }
                return name.local.unicodeScalars.first.map(W3C.XML.isNameStartChar) == true && !name.local.contains(":")
                    && scope.namespace(prefix: prefix) != nil
            }
    }
}
