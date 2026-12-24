// Copyright (c) 2018-2020 XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Vincent Esche on 12/17/18.
//

public import Foundation

struct DecimalBox: Equatable {

    let unboxed: Unboxed

    init(_ unboxed: Unboxed) {
        self.unboxed = unboxed
    }

    init?(xmlString: String) {
        guard let unboxed = Unboxed(string: xmlString) else {
            return nil
        }
        self.init(unboxed)
    }
}

extension DecimalBox: Box {
    var isNull: Bool {
        return false
    }

    var xmlString: String? {
        return "\(unboxed)"
    }
}

extension DecimalBox: SimpleBox {}

extension DecimalBox: CustomStringConvertible {
    var description: String {
        return unboxed.description
    }
}

extension DecimalBox {
    typealias Unboxed = Decimal
}
