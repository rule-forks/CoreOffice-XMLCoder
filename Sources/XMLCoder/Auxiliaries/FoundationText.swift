import Foundation

struct FoundationText {

    private var rest: Data
    private let trims: Bool
    private var piece = Piece.start
    private var follows = false

    private init(_ data: Data, trims: Bool) {
        rest = data
        self.trims = trims
    }
}

extension FoundationText {
    private mutating func differs() -> Bool {
        while let byte = rest.first {
            let differs =
                switch byte {
                case UInt8(ascii: "<"): markupDiffers()
                case UInt8(ascii: "&"): referenceDiffers()
                default: characterDiffers(byte)
                }
            if differs { return true }
        }
        return false
    }

    private var dropsPiece: Bool { trims && follows && piece == .blank }

    private mutating func markupDiffers() -> Bool {
        if rest.starts(with: "<![CDATA[".utf8) {
            let hasReturn = skip(past: "]]>").contains(UInt8(ascii: "\r"))
            let differs = dropsPiece || hasReturn
            follows = true
            piece = .start
            return differs
        }
        for (opening, closing) in [("<!--", "-->"), ("<?", "?>"), ("<!", ">")] where rest.starts(with: opening.utf8) {
            let differs = dropsPiece
            _ = skip(past: closing)
            piece = .start
            return differs
        }
        skipTag()
        follows = false
        piece = .start
        return false
    }

    private mutating func referenceDiffers() -> Bool {
        let differs = dropsPiece || trims && rest.starts(with: "&#".utf8)
        _ = skip(past: ";")
        follows = true
        piece = .start
        return differs
    }

    private mutating func characterDiffers(_ byte: UInt8) -> Bool {
        rest.removeFirst()
        switch byte {
        case UInt8(ascii: "\r"):
            let differs = dropsPiece
            piece = .blank
            return differs

        case UInt8(ascii: " "), UInt8(ascii: "\t"), UInt8(ascii: "\n"):
            if piece == .start { piece = .blank }
            return false

        case 0x80...:
            let differs = dropsPiece
            piece = opensBlank(byte) ? .blank : .text
            follows = true
            while let next = rest.first, 0x80..<0xC0 ~= next { rest.removeFirst() }
            return differs

        default:
            piece = .text
            follows = true
            return false
        }
    }

    private func opensBlank(_ byte: UInt8) -> Bool {
        byte < 0xC0 || byte == 0xC2 || 0xE1...0xE3 ~= byte
    }

    private mutating func skip(past closing: String) -> Data {
        let end = rest.range(of: Data(closing.utf8))?.upperBound ?? rest.endIndex
        defer { rest = rest[end...] }
        return rest[..<end]
    }

    private mutating func skipTag() {
        var quote: UInt8?
        while let byte = rest.popFirst() {
            if let open = quote {
                if byte == open { quote = nil }
            } else if byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "'") {
                quote = byte
            } else if byte == UInt8(ascii: ">") {
                return
            }
        }
    }
}

extension FoundationText {
    private enum Piece {
        case start
        case blank
        case text
    }

    static func differs(in data: Data, trims: Bool) -> Bool {
        var text = Self(data, trims: trims)
        return data.count >= longestToken || data.prefix(4).contains { $0 == 0 || $0 >= 0xFE } || text.differs()
    }
}

extension FoundationText {

    private static let longestToken = 10_000_000
}
