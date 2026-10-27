//
// CredentialManagerProtocolMock.swift
// Proton Pass - Created on 08/09/2026.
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

import Client
import Entities

/// Hand written because `CredentialManagerProtocol` carries an `@available(iOS 18, *)`
/// requirement that Sourcery's template cannot express.
/// `@unchecked Sendable`: the code under test awaits each call in turn, and tests read the records
/// only after awaiting it.
final class CredentialManagerProtocolMock: CredentialManagerProtocol, @unchecked Sendable {
    var stubbedIsAutoFillEnabled = true
    private(set) var removed = [CredentialIdentity]()
    private(set) var inserted = [CredentialIdentity]()
    private(set) var removeAllCredentialsCount = 0

    var isAutoFillEnabled: Bool {
        get async { stubbedIsAutoFillEnabled }
    }

    func remove(credentials: [CredentialIdentity]) async throws {
        removed.append(contentsOf: credentials)
    }

    func insert(credentials: [CredentialIdentity]) async throws {
        inserted.append(contentsOf: credentials)
    }

    func removeAllCredentials() async throws {
        removeAllCredentialsCount += 1
    }

    @available(iOS 18, *)
    func enableAutoFill() async -> Bool {
        true
    }
}
