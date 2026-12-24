// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/21/17.
//

import Foundation

extension DecodingError {
    static func typeMismatch(at path: [any CodingKey], expectation: Any.Type, reality: any Box) -> DecodingError {
        let description = "Expected to decode \(expectation) but found \(_typeDescription(of: reality)) instead."
        return .typeMismatch(expectation, Context(codingPath: path, debugDescription: description))
    }

    static func _typeDescription(of box: any Box) -> String {
        switch box {
        case is NullBox:
            return "a null value"

        case is BoolBox:
            return "a boolean value"

        case is DecimalBox:
            return "a decimal value"

        case is IntBox:
            return "a signed integer value"

        case is UIntBox:
            return "an unsigned integer value"

        case is FloatBox:
            return "a floating-point value"

        case is DoubleBox:
            return "a double floating-point value"

        case is UnkeyedBox:
            return "a array value"

        case is KeyedBox:
            return "a dictionary value"

        case _:
            return "\(type(of: box))"
        }
    }
}
