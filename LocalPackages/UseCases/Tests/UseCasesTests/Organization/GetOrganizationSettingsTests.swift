//
// GetOrganizationSettingsTests.swift
// Proton Pass - Created on 26/10/2026.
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
import ClientMocks
import Combine
import Entities
import EntitiesMocks
import Testing
import UseCases

@Suite(.tags(.useCase))
struct GetOrganizationSettingsTests {
    private let accessRepository = AccessRepositoryProtocolMock()
    private let organizationRepository = OrganizationRepositoryProtocolMock()
    private let settings = Organization.Settings(shareMode: .unrestricted,
                                                 itemShareMode: .enabled,
                                                 publicLinkMode: .enabled,
                                                 forceLockSeconds: 0,
                                                 exportMode: .anyone,
                                                 passwordPolicy: nil,
                                                 vaultCreateMode: nil,
                                                 aliasCreateMode: nil,
                                                 canStorePasskey: nil)
    private let businessAccess = UserAccess.mock(access: .mock(plan: .mockBusinessPlan))

    init() {
        accessRepository.stubbedAccess = .init(nil)
        accessRepository.stubbedAccesses = .init([])
        organizationRepository.stubbedGetOrganizationResult = .init(canUpdate: false, settings: settings)
    }

    @Test func `loads access when none has been published`() async throws {
        accessRepository.stubbedGetAccessResult = businessAccess

        let result = try await sut.execute(userId: nil)

        #expect(result == settings)
        #expect(accessRepository.invokedGetAccessCount == 1)
    }

    @Test func `uses published access without loading it`() async throws {
        accessRepository.stubbedAccess = .init(businessAccess)

        let result = try await sut.execute(userId: nil)

        #expect(result == settings)
        #expect(accessRepository.invokedGetAccessCount == 0)
    }

    @Test func `returns nil for a non business plan`() async throws {
        stub(plan: .mockFreePlan, organization: .mock())
        #expect(try await sut(userId: "user1") == nil)
        #expect(organizationRepository.invokedGetOrganizationfunction == false)
    }

    @Test func `returns the settings of the given user`() async throws {
        stub(plan: .mockBusinessPlan,
             organization: .mock(settings: .mock(canStorePasskey: .disabled)))

        let settings = try #require(await sut(userId: "user1"))

        #expect(settings.canStorePasskey == .disabled)
        #expect(settings.passkeysAllowed == false)
        #expect(organizationRepository.invokedGetOrganizationParameters?.userId == "user1")
    }

    @Test func `falls back to the current user when no user id is given`() async throws {
        stub(plan: .mockBusinessPlan, organization: .mock(settings: .mock(canStorePasskey: .allowed)))
        accessRepository.stubbedAccess = .init(.mock(userId: "currentUser",
                                                     access: .mock(plan: .mockBusinessPlan)))

        let settings = try #require(await sut())

        #expect(settings.passkeysAllowed == true)
        #expect(organizationRepository.invokedGetOrganizationParameters?.userId == "currentUser")
    }

    @Test func `returns nil when the user has no organization`() async throws {
        stub(plan: .mockBusinessPlan, organization: nil)
        #expect(try await sut(userId: "user1") == nil)
    }

    @Test func `reads the plan from memory instead of the database when the access is cached`() async throws {
        stub(plan: .mockBusinessPlan, organization: .mock())
        accessRepository.stubbedAccesses = .init([.mock(userId: "user1",
                                                        access: .mock(plan: .mockBusinessPlan))])

        _ = try await sut(userId: "user1")

        #expect(accessRepository.invokedGetAccessfunction == false)
    }
}

private extension GetOrganizationSettingsTests {
    var sut: GetOrganizationSettings {
        GetOrganizationSettings(accessRepository: accessRepository,
                                organizationRepository: organizationRepository)
    }

    func stub(plan: Plan, organization: Organization?) {
        accessRepository.stubbedGetAccessResult = .mock(userId: "user1", access: .mock(plan: plan))
        organizationRepository.stubbedGetOrganizationResult = organization
    }
}
