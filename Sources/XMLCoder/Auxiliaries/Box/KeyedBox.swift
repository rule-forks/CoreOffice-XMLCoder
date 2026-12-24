// Copyright (c) 2018-2020 XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Vincent Esche on 11/19/18.
//

struct KeyedBox {

    var elements = Elements()
    var attributes = Attributes()
}

extension KeyedBox {
    init<E, A>(elements: E, attributes: A)
    where
        E: Swift.Sequence,
        E.Element == (Key, any Element),
        A: Swift.Sequence,
        A.Element == (Key, any Attribute)
    {
        let elements = Elements(elements)
        let attributes = Attributes(attributes)
        self.init(elements: elements, attributes: attributes)
    }
}

extension KeyedBox: Box {
    var isNull: Bool {
        return false
    }

    var xmlString: String? {
        return nil
    }
}

extension KeyedBox: CustomStringConvertible {
    var description: String {
        return "{attributes: \(attributes), elements: \(elements)}"
    }
}

extension KeyedBox {
    typealias Key = String
    typealias Attribute = SimpleBox
    typealias Element = Box

    typealias Attributes = KeyedStorage<Key, any Attribute>
    typealias Elements = KeyedStorage<Key, any Element>

    var unboxed: (elements: Elements, attributes: Attributes) {
        return (
            elements: elements,
            attributes: attributes
        )
    }

    var value: (any SimpleBox)? {
        return elements.values.first as? any SimpleBox
    }
}
