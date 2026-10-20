//
// Passkey+Test.swift
// Proton Pass - Created on 20/10/2026.
// Copyright (c) 2026 Proton Technologies AG
//
// This file is part of Proton Pass.
//
// Proton Pass is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Proton Pass is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Proton Pass. If not, see https://www.gnu.org/licenses/.

import Entities
import Foundation

extension Passkey {
    static var sample: Passkey {
        var passkey = Passkey()
        passkey.keyID = "key-id"
        passkey.rpID = "example.com"
        passkey.userName = "john.doe"
        passkey.credentialID = Data("credential".utf8)
        passkey.userHandle = Data("handle".utf8)
        return passkey
    }
}
