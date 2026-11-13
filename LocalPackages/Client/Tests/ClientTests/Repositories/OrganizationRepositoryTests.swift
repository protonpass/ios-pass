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
    private let userId = "user-1"
    private let local = LocalOrganizationDatasource(databaseService: DatabaseService(inMemory: true))
    private let remote = RemoteOrganizationDatasourceFake()
    private let sut: OrganizationRepository

    init() {
        sut = OrganizationRepository(localDatasource: local,
                                     remoteDatasource: remote,
                                     logManager: LogManagerProtocolMock())
    }

    /// The server keeps returning an organization, without settings, to a user no policy applies to anymore.
    @Test func `refreshing to an organization without settings clears the stored policies`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(.mock(settings: nil))

        try await sut.refreshOrganization(userId: userId)

        let stored = try #require(try await local.getOrganization(userId: userId))
        #expect(stored.settings == nil)
    }
}

private actor RemoteOrganizationDatasourceFake: RemoteOrganizationDatasourceProtocol {
    private var organization: Organization?

    func set(_ organization: Organization?) {
        self.organization = organization
    }

    func getOrganization(userId: String) async throws -> Organization? {
        organization
    }

    func getOrganizationKey(userId: String) async throws -> OrganizationKey {
        throw CancellationError()
    }
}
