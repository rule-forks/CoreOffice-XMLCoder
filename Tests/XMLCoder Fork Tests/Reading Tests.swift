import Foundation
import Testing

@testable import XMLCoder

/// Holds the reading over rule.codes' parser to what the original reads with Foundation's.
@Suite(.serialized)
struct `Reading Tests` {
    static let documents = [
        "<a/>",
        "<a b='1' c=\"2\">x</a>",
        "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!-- c --><a>\n  <b>x</b>\n  <b> y </b>\n</a>\n<!-- d -->",
        "<a>x &amp; y &lt;z&gt;</a>",
        "<a>&amp; &amp;</a>",
        "<a>x&#160;y&#10;&#13;z</a>",
        "<a>x<!-- c --> <![CDATA[ y ]]> z<![CDATA[]]><![CDATA[w]]></a>",
        "<a>x\r\n\r\ny\rz</a>",
        "<a>\r\n\r\n  <b>1</b>\r\n\r\n  <b>2 &amp;\r\n &lt;</b>\r\n</a>",
        "<p:a xmlns:p='u' xmlns='v' p:b='1' c='2'><c p:d='3' xmlns='w'/><p:e xml:lang='nl'/></p:a>",
        "<a xmlns:p='u' xmlns:q='u'><b p:x='1' q:x='2'/></a>",
        "<a b=' x\n\ty &#10; '>é 日本 🎉\u{A0}</a>",
        "<a>2 &amp;-->\r\n &lt;</a>",
        "<a>x \u{2028}&amp; y</a>",
        "<a>x &amp; é <!-- c --> &lt;</a>",
        "<a><![CDATA[x\r\ny]]></a>",
        "<!DOCTYPE a SYSTEM \"a.dtd\"><a>x</a>",
        "<!DOCTYPE a PUBLIC \"-//A//B\" \"a.dtd\"><a>x</a>",
        "<!DOCTYPE a [<!ENTITY e \"x y\"><!ATTLIST a b CDATA \"1\">]><a>&e; z</a>",
        "<?p q?><a><?p q?>x<?r?>y</a>",
        "\u{FEFF}<a>x</a>",
        "<a><b><c> </c> <c/></b>\t<d></d></a>",
        "<a xmlns:p='relative path' p:b='1'>x</a>",
    ]

    /// Reads one document both ways, under each choice the decoder has; the answer names a difference.
    static func difference(_ data: Data) -> String? {
        for choice in 0..<8 {
            let (namespaces, trims, removes) = (choice & 1 > 0, choice & 2 > 0, choice & 4 > 0)
            let parser = XMLStackParser(trimValueWhitespaces: trims, removeWhitespaceElements: removes)
            guard let read = parser.read(data, shouldProcessNamespaces: namespaces) else { continue }
            #if !canImport(Darwin)
                // FoundationXML ends the process at an instruction without data, such as <?r?>.
                if String(decoding: data, as: UTF8.self).contains(/<\?[^\s?]+\s*\?>/) { continue }
            #endif
            let original = XMLStackParser(trimValueWhitespaces: trims, removeWhitespaceElements: removes)
            let expected = try? original.readWithFoundation(data, errorContextLength: 0, shouldProcessNamespaces: namespaces)
            guard let expected, described(read) == described(expected) else {
                return "choice \(choice): \(described(read)) is not \(expected.map(described) ?? "refused")"
            }
        }
        return nil
    }

    /// The tree as text, with the attributes in one order: Foundation gives them in none.
    static func described(_ element: XMLCoderElement) -> String {
        let attributes = element.attributes.map { "\($0.key)=\($0.value.debugDescription)" }.sorted()
        return "(\(element.key) \(attributes) \(element.stringValue.debugDescription) \(element.containsTextNodes)"
            + element.elements.map(described).joined() + ")"
    }

    @Test(arguments: documents)
    func `A document reads as with Foundation`(_ document: String) {
        #expect(Self.difference(Data(document.utf8)) == nil)
    }

    @Test
    func `An instruction without data is passed over`() throws {
        let root = try #require(XMLStackParser().read(Data("<a><?r?>x</a>".utf8), shouldProcessNamespaces: false))
        #expect(root == XMLCoderElement(key: "a", stringValue: "x"))
    }

    @Test(arguments: [String.Encoding.utf16LittleEndian, .utf16BigEndian, .isoLatin1])
    func `A document in another encoding reads as with Foundation`(_ encoding: String.Encoding) throws {
        let name = encoding == .isoLatin1 ? "ISO-8859-1" : "UTF-16"
        let text = "<?xml version=\"1.0\" encoding=\"\(name)\"?><a b='é'>é &amp; x\r\n\r\ny</a>"
        let mark: [UInt8] =
            switch encoding {
            case .utf16LittleEndian: [0xFF, 0xFE]
            case .utf16BigEndian: [0xFE, 0xFF]
            default: []
            }
        #expect(Self.difference(Data(mark) + (try #require(text.data(using: encoding)))) == nil)
    }

    @Test
    func `A changed document reads as with Foundation, or is left to it`() {
        var generator = Generator(state: UInt64(ProcessInfo.processInfo.environment["READING_SEED"] ?? "") ?? 6188)
        let pieces = [
            "<", ">", "/", "&", ";", "&amp;", "&#32;", "&#x41;", " ", "\n", "\r\n", "]]>", "<![CDATA[", "<!--", "-->", "--",
            "<b>", "</b>", "<p:b>", "</p:b>", " xmlns:p='u'", " xmlns=''", " p:c='1'", " c='<'", "'", "\"", "=", ":", "é", "\u{A0}",
            "\u{2028}", "\0", "\u{1}", "<?xml version='1.0'?>", "<?xml version='1.1'?>", "<?xml x?>", "x", "1", "-", ".",
        ]
        let count = Int(ProcessInfo.processInfo.environment["READING_CASES"] ?? "") ?? 2000
        for _ in 0..<count {
            var scalars = Array(Self.documents.randomElement(using: &generator)!.unicodeScalars)
            for _ in 0..<Int.random(in: 1...3, using: &generator) {
                let start = Int.random(in: 0...scalars.count, using: &generator)
                let end = min(scalars.count, start + [0, 0, 1, 1, 4].randomElement(using: &generator)!)
                scalars.replaceSubrange(start..<end, with: pieces.randomElement(using: &generator)!.unicodeScalars)
            }
            let document = String(String.UnicodeScalarView(scalars))
            if let difference = Self.difference(Data(document.utf8)) {
                Issue.record("\(document.debugDescription): \(difference)")
            }
        }
    }
}

/// Gives the same numbers in each run.
struct Generator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
