//
// GetCurrentShareInviteInformationsTests.swift
// Proton Pass - Created on 05/11/2026.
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
import EntitiesMocks
import Testing
import UseCases
import UseCasesMocks

@MainActor
@Suite(.tags(.useCase))
struct GetCurrentShareInviteInformationsTests {
    let shareInviteService = ShareInviteService()
    let featureFlags = GetFeatureFlagStatusUseCaseMock()

    init() {
        let viewer = InviteRecommendationType.email("viewer@proton.me")
        shareInviteService.currentSelectedElement.send(.vault(.random()))
        shareInviteService.setInvitesAndKeys(with: [viewer: [PublicKey(value: "key")]])
        shareInviteService.setInvitesAndRoles(with: [viewer: .read])
        shareInviteService.setViewersCanSeePasswords(false)
    }

    var sut: GetCurrentShareInviteInformations {
        GetCurrentShareInviteInformations(shareInviteService: shareInviteService,
                                          getFeatureFlagStatus: featureFlags)
    }

    @Test func `sharing infos never hide passwords with the flag off`() {
        featureFlags.stubbedExecuteResult = false

        #expect(sut().map(\.hideSensitiveContent) == [false])
    }

    @Test func `sharing infos hide viewer passwords with the flag on`() {
        featureFlags.stubbedExecuteResult = true

        #expect(sut().map(\.hideSensitiveContent) == [true])
        #expect(featureFlags.invokedExecuteParameters?.flag as? FeatureFlagType == .passShareWithHiddenPassword)
    }
}
