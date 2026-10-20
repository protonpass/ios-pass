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
