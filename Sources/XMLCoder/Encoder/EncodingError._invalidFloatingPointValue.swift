// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/22/17.
//

import Foundation

extension EncodingError {
    static func _invalidFloatingPointValue<T: FloatingPoint>(_ value: T, at codingPath: [any CodingKey]) -> EncodingError {
        let valueDescription: String
        if value == T.infinity {
            valueDescription = "\(T.self).infinity"
        } else if value == -T.infinity {
            valueDescription = "-\(T.self).infinity"
        } else {
            valueDescription = "\(T.self).nan"
        }

        let debugDescription = """
                Unable to encode \(valueDescription) directly in XML. \
                Use XMLEncoder.NonConformingFloatEncodingStrategy.convertToString \
                to specify how the value should be encoded.
            """
        return .invalidValue(value, EncodingError.Context(codingPath: codingPath, debugDescription: debugDescription))
    }
}
