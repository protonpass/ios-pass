//
// RefreshOrganizationTests.swift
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
import UseCases

@Suite(.tags(.useCase))
struct RefreshOrganizationTests {
    private let userId = "user-1"
    private let local = LocalOrganizationDatasource(databaseService: DatabaseService(inMemory: true))
    private let remote = RemoteOrganizationDatasourceFake()
    private let sut: RefreshOrganization

    init() {
        sut = RefreshOrganization(localDatasource: local,
                                  organizationRepository: OrganizationRepository(localDatasource: local,
                                                                                 remoteDatasource: remote,
                                                                                 logManager: LogManagerProtocolMock()))
    }

    @Test func `a first stored organization that disables passkeys is a policy change`() async throws {
        await remote.set(.mock(settings: .mock(canStorePasskey: .disabled)))

        #expect(try await sut(userId: userId).passkeyPolicyChanged)
    }

    @Test func `losing an organization that disabled passkeys is a policy change`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(nil)

        #expect(try await sut(userId: userId).passkeyPolicyChanged)
    }

    @Test func `enabling passkeys is a policy change`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(.mock(settings: .mock(canStorePasskey: .allowed)))

        #expect(try await sut(userId: userId).passkeyPolicyChanged)
    }

    @Test func `an explicit allowed policy is not a change from an unset one`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: nil)), userId: userId)
        await remote.set(.mock(settings: .mock(canStorePasskey: .allowed)))

        #expect(try await !sut(userId: userId).passkeyPolicyChanged)
    }

    @Test func `an unchanged disabled policy is not a change`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(.mock(settings: .mock(canStorePasskey: .disabled)))

        #expect(try await !sut(userId: userId).passkeyPolicyChanged)
    }

    @Test func `a missing local organization is fetched from the server once`() async throws {
        await remote.set(.mock(settings: .mock(canStorePasskey: .allowed)))

        _ = try await sut(userId: userId)

        #expect(await remote.getOrganizationCount == 1)
    }

    @Test func `the refreshed organization is returned`() async throws {
        let organization = Organization.mock(settings: .mock(canStorePasskey: .disabled))
        await remote.set(organization)

        #expect(try await sut(userId: userId).organization == organization)
    }
}

private actor RemoteOrganizationDatasourceFake: RemoteOrganizationDatasourceProtocol {
    private var organization: Organization?
    private(set) var getOrganizationCount = 0

    func set(_ organization: Organization?) {
        self.organization = organization
    }

    func getOrganization(userId: String) async throws -> Organization? {
        getOrganizationCount += 1
        return organization
    }

    func getOrganizationKey(userId: String) async throws -> OrganizationKey {
        throw CancellationError()
    }
}
