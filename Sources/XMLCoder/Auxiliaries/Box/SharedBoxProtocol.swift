// Copyright (c) 2018-2020 XMLCoder contributors
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
//  Created by Vincent Esche on 12/17/18.
//

protocol SharedBoxProtocol: TypeErasedSharedBoxProtocol {
    associatedtype B: Box
    func unbox() -> B
}

extension SharedBoxProtocol {
    func typeErasedUnbox() -> any Box {
        return unbox()
    }
}
