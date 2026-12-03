//
// SetShareInviteVaultTests.swift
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

@MainActor
@Suite(.tags(.useCase))
struct SetShareInviteVaultTests {
    @Test func `a new share flow starts with viewers able to see passwords`() {
        let shareInviteService = ShareInviteService()
        shareInviteService.setViewersCanSeePasswords(false)
        let sut = SetShareInviteVault(shareInviteService: shareInviteService,
                                      getVaultItemCount: GetVaultItemCountStub())

        sut(with: .vault(.random()))

        #expect(shareInviteService.viewersCanSeePasswords)
    }
}

private struct GetVaultItemCountStub: GetVaultItemCountUseCase {
    func execute(for shareId: String, and type: ItemContentType?) -> Int {
        0
    }
}
