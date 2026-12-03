//
// SharingInfosTests.swift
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

import Entities
import EntitiesMocks
import Testing

@Suite(.tags(.entity))
struct SharingInfosTests {
    @Test func `invitee data carries each recipient's hidden-password flag`() {
        let key = ItemKey(key: "key", keyRotation: 1)
        let viewer = infos(email: "viewer@proton.me", role: .read, hideSensitiveContent: true)
        let editor = infos(email: "editor@proton.me", role: .write, hideSensitiveContent: false)

        #expect(viewer.existingInvitee(keys: [key]) ==
            .existing(email: "viewer@proton.me", keys: [key], role: .read, hideSensitiveContent: true))
        #expect(editor.newInvitee(signature: "signature") ==
            .new(email: "editor@proton.me", signature: "signature", role: .write, hideSensitiveContent: false))
        #expect(viewer.newInvitee(signature: "signature") ==
            .new(email: "viewer@proton.me", signature: "signature", role: .read, hideSensitiveContent: true))
    }
}

private func infos(email: String, role: ShareRole, hideSensitiveContent: Bool) -> SharingInfos {
    SharingInfos(shareElement: .vault(.random()),
                 email: email,
                 destinationName: "",
                 groupInfo: nil,
                 role: role,
                 receiverPublicKeys: nil,
                 itemsNum: 0,
                 hideSensitiveContent: hideSensitiveContent)
}
