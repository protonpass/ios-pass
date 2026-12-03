//
// ShareInviteServiceTests.swift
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

@testable import Client
import Entities
import EntitiesMocks
import Testing

@MainActor
@Suite(.tags(.manager))
struct ShareInviteServiceTests {
    let sut = ShareInviteService()
    let viewer = InviteRecommendationType.email("viewer@proton.me")
    let newViewer = InviteRecommendationType.email("new-viewer@proton.me")
    let editor = InviteRecommendationType.email("editor@proton.me")
    let admin = InviteRecommendationType.email("admin@proton.me")

    init() {
        sut.currentSelectedElement.send(.vault(.random()))
        sut.setInvitesAndKeys(with: [viewer: [PublicKey(value: "key")],
                                     newViewer: nil,
                                     editor: [PublicKey(value: "key")],
                                     admin: nil])
        sut.setInvitesAndRoles(with: [viewer: .read, newViewer: .read, editor: .write, admin: .manager])
    }

    @Test(arguments: [
        (false, true, Set(["viewer@proton.me", "new-viewer@proton.me"])),
        (true, true, Set<String>()),
        (false, false, Set<String>())
    ])
    func `only final viewers get hidden passwords when viewers cannot see them`(viewersCanSeePasswords: Bool,
                                                                                 enabled: Bool,
                                                                                 hidden: Set<String>) {
        sut.setViewersCanSeePasswords(viewersCanSeePasswords)

        let infos = sut.getSharingInfos(hidingViewerPasswordsEnabled: enabled)

        #expect(infos.count == 4)
        #expect(Set(infos.filter(\.hideSensitiveContent).map(\.email)) == hidden)
    }

    @Test func `a role changed after the toggle decides the flag`() {
        sut.setViewersCanSeePasswords(false)
        sut.setInvitesAndRoles(with: [viewer: .manager, newViewer: .read, editor: .read, admin: .manager])

        let infos = sut.getSharingInfos(hidingViewerPasswordsEnabled: true)

        #expect(Set(infos.filter(\.hideSensitiveContent).map(\.email)) == ["new-viewer@proton.me",
                                                                            "editor@proton.me"])
    }

    @Test func `reset restores visible passwords`() {
        sut.setViewersCanSeePasswords(false)

        sut.resetShareInviteInformations()

        #expect(sut.viewersCanSeePasswords)
    }
}
