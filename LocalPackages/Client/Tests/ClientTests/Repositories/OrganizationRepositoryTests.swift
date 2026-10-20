//
// OrganizationRepositoryTests.swift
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

import Client
import CoreMocks
import Entities
import EntitiesMocks
import Testing

@Suite(.tags(.repository))
struct OrganizationRepositoryTests {
    @Test func `refreshing to no organization removes the stored one`() async throws {
        let userId = "user-1"
        let local = LocalOrganizationDatasource(databaseService: DatabaseService(inMemory: true))
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        let sut = OrganizationRepository(localDatasource: local,
                                         remoteDatasource: NoOrganizationRemoteDatasource(),
                                         logManager: LogManagerProtocolMock())

        let refreshed = try await sut.refreshOrganization(userId: userId)

        #expect(refreshed == nil)
        #expect(try await local.getOrganization(userId: userId) == nil)
    }
}

private struct NoOrganizationRemoteDatasource: RemoteOrganizationDatasourceProtocol {
    func getOrganization(userId: String) async throws -> Organization? {
        nil
    }

    func getOrganizationKey(userId: String) async throws -> OrganizationKey {
        throw CancellationError()
    }
}
