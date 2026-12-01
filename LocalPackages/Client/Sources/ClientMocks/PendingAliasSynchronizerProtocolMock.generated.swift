// Generated using Sourcery 2.4.1 — https://github.com/krzysztofzablocki/Sourcery
// DO NOT EDIT
// Proton Pass.
// Copyright (c) 2023 Proton Technologies AG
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

import Client
import Core
import Entities
import Foundation

public final class PendingAliasSynchronizerProtocolMock: @unchecked Sendable, PendingAliasSynchronizerProtocol {

    public init() {}

    // MARK: - createPendingAliases
    public var createPendingAliasesUserIdThrowableError1: Error?
    public var closureCreatePendingAliases: () -> () = {}
    public var invokedCreatePendingAliasesfunction = false
    public var invokedCreatePendingAliasesCount = 0
    public var invokedCreatePendingAliasesParameters: (userId: String, Void)?
    public var invokedCreatePendingAliasesParametersList = [(userId: String, Void)]()

    public func createPendingAliases(userId: String) async throws {
        invokedCreatePendingAliasesfunction = true
        invokedCreatePendingAliasesCount += 1
        invokedCreatePendingAliasesParameters = (userId, ())
        if let error = createPendingAliasesUserIdThrowableError1 {
            throw error
        }
        closureCreatePendingAliases()
    }
}
