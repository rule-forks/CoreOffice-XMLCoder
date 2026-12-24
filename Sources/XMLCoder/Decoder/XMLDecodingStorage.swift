// Copyright (c) 2017-2020 Shawn Moore and XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Shawn Moore on 11/20/17.
//

import Foundation

struct XMLDecodingStorage {

    private var containers: [any Box] = []

    init() {}
}

extension XMLDecodingStorage {

    var count: Int {
        return containers.count
    }

    func topContainer() -> (any Box)? {
        return containers.last
    }

    mutating func push(container: any Box) {
        if let keyedBox = container as? KeyedBox {
            containers.append(SharedBox(keyedBox))
        } else if let unkeyedBox = container as? UnkeyedBox {
            containers.append(SharedBox(unkeyedBox))
        } else {
            containers.append(container)
        }
    }

    @discardableResult
    mutating func popContainer() -> (any Box)? {
        guard !containers.isEmpty else {
            return nil
        }
        return containers.removeLast()
    }
}
