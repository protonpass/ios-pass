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

@preconcurrency import Combine
import Client
import CoreMocks
import Entities
import EntitiesMocks
import Foundation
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

    @Test func `refreshing to no organization removes the stored one`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(nil)

        let refreshed = try await sut.refreshOrganization(userId: userId)

        #expect(refreshed == nil)
        #expect(try await local.getOrganization(userId: userId) == nil)
    }

    @Test func `a first stored organization that disables passkeys is a policy change`() async throws {
        await remote.set(.mock(settings: .mock(canStorePasskey: .disabled)))

        #expect(try await policyChanges { try await sut.refreshOrganization(userId: userId) } == [userId])
    }

    @Test func `losing an organization that disabled passkeys is a policy change`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(nil)

        #expect(try await policyChanges { try await sut.refreshOrganization(userId: userId) } == [userId])
    }

    @Test func `enabling passkeys is a policy change`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(.mock(settings: .mock(canStorePasskey: .allowed)))

        #expect(try await policyChanges { try await sut.refreshOrganization(userId: userId) } == [userId])
    }

    @Test func `an explicit allowed policy is not a change from an unset one`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: nil)), userId: userId)
        await remote.set(.mock(settings: .mock(canStorePasskey: .allowed)))

        #expect(try await policyChanges { try await sut.refreshOrganization(userId: userId) }.isEmpty)
    }

    @Test func `an unchanged disabled policy is not a change`() async throws {
        try await local.upsertOrganization(.mock(settings: .mock(canStorePasskey: .disabled)), userId: userId)
        await remote.set(.mock(settings: .mock(canStorePasskey: .disabled)))

        #expect(try await policyChanges { try await sut.refreshOrganization(userId: userId) }.isEmpty)
    }

    @Test func `a cache miss in getOrganization reports the change it stores`() async throws {
        await remote.set(.mock(settings: .mock(canStorePasskey: .disabled)))

        #expect(try await policyChanges { try await sut.getOrganization(userId: userId) } == [userId])
    }

    @Test func `a failed read of the stored organization does not block the refresh`() async throws {
        let sut = OrganizationRepository(localDatasource: FailingReadLocalDatasource(wrapped: local),
                                         remoteDatasource: remote,
                                         logManager: LogManagerProtocolMock())
        await remote.set(.mock(settings: .mock(canStorePasskey: .disabled)))

        let refreshed = try await sut.refreshOrganization(userId: userId)

        #expect(refreshed?.settings?.canStorePasskey == .disabled)
        #expect(try await local.getOrganization(userId: userId)?.settings?.canStorePasskey == .disabled)
    }

    private func policyChanges(during operation: () async throws -> Organization?) async throws -> [String] {
        let recorder = Recorder()
        let cancellable = sut.passkeyPolicyChanges.sink { recorder.append($0) }
        defer { cancellable.cancel() }
        _ = try await operation()
        return recorder.values
    }
}

/// `@unchecked Sendable`: every access to `stored` goes through `lock`.
private final class Recorder: @unchecked Sendable {
    private let lock = NSLock()
    private var stored = [String]()

    var values: [String] {
        lock.withLock { stored }
    }

    func append(_ value: String) {
        lock.withLock { stored.append(value) }
    }
}

/// Fails every read and passes writes through, like a stored row that can no longer be decoded
private struct FailingReadLocalDatasource: LocalOrganizationDatasourceProtocol {
    let wrapped: any LocalOrganizationDatasourceProtocol

    func getOrganization(userId: String) async throws -> Organization? {
        throw CocoaError(.coderReadCorrupt)
    }

    func upsertOrganization(_ organization: Organization, userId: String) async throws {
        try await wrapped.upsertOrganization(organization, userId: userId)
    }

    func removeOrganization(userId: String) async throws {
        try await wrapped.removeOrganization(userId: userId)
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
