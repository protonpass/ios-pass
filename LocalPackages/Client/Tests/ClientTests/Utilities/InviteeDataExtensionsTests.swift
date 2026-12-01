//
// InviteeDataExtensionsTests.swift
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
import Testing

@Suite(.tags(.utilities))
struct InviteeDataExtensionsTests {
    @Test func `invitee data carries the hidden flag into both request kinds`() {
        let sut: [InviteeData] = [
            .existing(email: "viewer@proton.me", keys: [], role: .read, hideSensitiveContent: true),
            .existing(email: "editor@proton.me", keys: [], role: .write, hideSensitiveContent: false),
            .new(email: "new-viewer@proton.me", signature: "sig", role: .read, hideSensitiveContent: true),
            .new(email: "new-admin@proton.me", signature: "sig", role: .manager, hideSensitiveContent: false)
        ]

        let existing = sut.existingUserInvitesRequests(targetType: .vault, itemId: nil)
        let new = sut.newUserInvitesRequests(targetType: .vault, itemId: nil)

        #expect(existing.map(\.email) == ["viewer@proton.me", "editor@proton.me"])
        #expect(existing.map(\.hideSensitiveContent) == [true, false])
        #expect(new.map(\.email) == ["new-viewer@proton.me", "new-admin@proton.me"])
        #expect(new.map(\.hideSensitiveContent) == [true, false])
    }
}
