//
// ArePasskeysAllowedTests.swift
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

@testable import UseCases
import Client
import ClientMocks
import CoreMocks
import Entities
import EntitiesMocks
import Foundation
import Testing

@Suite(.tags(.useCase))
struct ArePasskeysAllowedTests {
    private let getOrganizationSettings: GetOrganizationSettingsUseCaseMock
    private let sut: any ArePasskeysAllowedUseCase

    init() {
        getOrganizationSettings = GetOrganizationSettingsUseCaseMock()
        sut = ArePasskeysAllowed(getOrganizationSettings: getOrganizationSettings,
                                 logManager: LogManagerProtocolMock())
    }
}

extension ArePasskeysAllowedTests {
    @Test func `Allowed when the organization allows passkeys`() async {
        getOrganizationSettings.settingsByUserId["user1"] = .mock(canStorePasskey: .allowed)
        #expect(await sut(userId: "user1") == true)
    }

    @Test func `Not allowed when the organization disables passkeys`() async {
        getOrganizationSettings.settingsByUserId["user1"] = .mock(canStorePasskey: .disabled)
        #expect(await sut(userId: "user1") == false)
    }

    @Test func `Allowed when the user has no organization`() async {
        #expect(await sut(userId: "user1") == true)
    }

    @Test func `Allowed when the policy cannot be read`() async {
        // Reading the policy touches the database and the network. Callers run after destructive
        // work or hold an open extension request, so a failure must never block passkeys.
        getOrganizationSettings.stubbedError = URLError(.notConnectedToInternet)
        getOrganizationSettings.settingsByUserId["user1"] = .mock(canStorePasskey: .disabled)
        #expect(await sut(userId: "user1") == true)
    }
}

@Suite(.tags(.useCase))
struct ArePasskeysAllowedLocallyTests {
    private let accessDatasource = LocalAccessDatasourceProtocolMock()
    private let datasource = LocalOrganizationDatasourceStub()

    private var sut: ArePasskeysAllowedLocally {
        ArePasskeysAllowedLocally(localAccessDatasource: accessDatasource,
                                  localOrganizationDatasource: datasource,
                                  logManager: LogManagerProtocolMock())
    }

    @Test func `Not allowed when the stored organization disables passkeys`() async {
        datasource.organization = .mock(settings: .mock(canStorePasskey: .disabled))
        #expect(await sut(userId: "user1") == false)
    }

    @Test func `Allowed when a stored non business plan has a disabling organization`() async {
        accessDatasource.stubbedGetAccessResult = .mock(userId: "user1", access: .mock(plan: .mockFreePlan))
        datasource.organization = .mock(settings: .mock(canStorePasskey: .disabled))
        #expect(await sut(userId: "user1") == true)
    }

    @Test func `Not allowed when a stored business plan has a disabling organization`() async {
        accessDatasource.stubbedGetAccessResult = .mock(userId: "user1", access: .mock(plan: .mockBusinessPlan))
        datasource.organization = .mock(settings: .mock(canStorePasskey: .disabled))
        #expect(await sut(userId: "user1") == false)
    }

    @Test func `Allowed when no organization is stored`() async {
        #expect(await sut(userId: "user1") == true)
    }

    @Test func `Allowed when the stored organization cannot be read`() async {
        datasource.organization = .mock(settings: .mock(canStorePasskey: .disabled))
        datasource.error = URLError(.cannotOpenFile)
        #expect(await sut(userId: "user1") == true)
    }
}

/// `@unchecked Sendable`: tests set the stubs before running the code under test, which only reads them.
private final class LocalOrganizationDatasourceStub: LocalOrganizationDatasourceProtocol, @unchecked Sendable {
    var organization: Organization?
    var error: (any Error)?

    func getOrganization(userId: String) async throws -> Organization? {
        if let error {
            throw error
        }
        return organization
    }

    func upsertOrganization(_ organization: Organization, userId: String) async throws {}

    func removeOrganization(userId: String) async throws {}
}
