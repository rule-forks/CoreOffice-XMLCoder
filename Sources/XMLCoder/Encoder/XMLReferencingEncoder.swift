// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/25/17.
//

import Foundation

class XMLReferencingEncoder: XMLEncoderImplementation {

    let encoder: XMLEncoderImplementation

    private let reference: Reference

    init(
        referencing encoder: XMLEncoderImplementation,
        at index: Int,
        wrapping sharedUnkeyed: SharedBox<UnkeyedBox>
    ) {
        self.encoder = encoder
        reference = .unkeyed(sharedUnkeyed, index)
        super.init(
            options: encoder.options,
            nodeEncodings: encoder.nodeEncodings,
            codingPath: encoder.codingPath
        )

        codingPath.append(XMLKey(index: index))
    }

    init(
        referencing encoder: XMLEncoderImplementation,
        key: any CodingKey,
        convertedKey: any CodingKey,
        wrapping sharedKeyed: SharedBox<KeyedBox>
    ) {
        self.encoder = encoder
        reference = .keyed(sharedKeyed, convertedKey.stringValue)
        super.init(
            options: encoder.options,
            nodeEncodings: encoder.nodeEncodings,
            codingPath: encoder.codingPath
        )

        codingPath.append(key)
    }

    init(
        referencing encoder: XMLEncoderImplementation,
        key: any CodingKey,
        convertedKey: any CodingKey,
        wrapping sharedKeyed: SharedBox<ChoiceBox>
    ) {
        self.encoder = encoder
        reference = .choice(sharedKeyed, convertedKey.stringValue)
        super.init(
            options: encoder.options,
            nodeEncodings: encoder.nodeEncodings,
            codingPath: encoder.codingPath
        )

        codingPath.append(key)
    }

    override var canEncodeNewValue: Bool {
        return storage.count == codingPath.count - encoder.codingPath.count - 1
    }

    deinit {
        let box: any Box
        switch self.storage.count {
        case 0: box = KeyedBox()
        case 1: box = self.storage.popContainer()
        default: fatalError("Referencing encoder deallocated with multiple containers on stack.")
        }

        switch self.reference {
        case .unkeyed(let sharedUnkeyedBox, let index):
            sharedUnkeyedBox.withShared { unkeyedBox in
                unkeyedBox.insert(box, at: index)
            }

        case .keyed(let sharedKeyedBox, let key):
            sharedKeyedBox.withShared { keyedBox in
                keyedBox.elements.append(box, at: key)
            }

        case .choice(let sharedChoiceBox, let key):
            sharedChoiceBox.withShared { choiceBox in
                choiceBox.element = box
                choiceBox.key = key
            }
        }
    }
}

extension XMLReferencingEncoder {

    private enum Reference {
        case unkeyed(SharedBox<UnkeyedBox>, Int)

        case keyed(SharedBox<KeyedBox>, String)

        case choice(SharedBox<ChoiceBox>, String)
    }
}
