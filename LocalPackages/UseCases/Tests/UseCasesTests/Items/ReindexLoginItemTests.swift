//
// ReindexLoginItemTests.swift
// Proton Pass - Created on 08/10/2026.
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
//

import Client
import Entities
import EntitiesMocks
import Foundation
import Testing
import UseCases

@Suite(.tags(.useCase))
struct ReindexLoginItemTests {
    private let manager = CredentialManagerProtocolMock()
    private let getOrganizationSettings = GetOrganizationSettingsUseCaseMock()
    private let sut: ReindexLoginItem

    init() {
        sut = ReindexLoginItem(manager: manager,
                               matchUrls: MatchUrls(getRootDomain: GetRootDomain()),
                               mapServiceIdentifierToUrl: MapASCredentialServiceIdentifierToURL(),
                               getOrganizationSettings: getOrganizationSettings)
    }

    @Test func `removes the one-time code identities of a website switched to never`() async throws {
        let login = LogInItemData.mock(autofillUrls: [
            .init(url: "https://never.example", mode: .never),
            .init(url: "https://kept.example", mode: .default)
        ])
        let item = ItemContent(shareId: "share", itemUuid: "uuid", userId: "user",
                               item: .random(itemId: "item"),
                               name: "Login", note: "", contentData: .login(login), customFields: [],
                               simpleLoginNote: nil)

        try await sut(item: item, identifiers: [], lastUseTime: .now)

        #expect(Set(manager.removed.compactMap(\.oneTimeCodeUrl)) == [
            "https://never.example",
            "https://kept.example"
        ])
        #expect(Set(manager.removed.compactMap(\.passwordUrl)) == [
            "https://never.example",
            "https://kept.example"
        ])
        #expect(manager.inserted.compactMap(\.oneTimeCodeUrl) == ["https://kept.example"])
        #expect(manager.inserted.compactMap(\.passwordUrl) == ["https://kept.example"])
    }

    @Test func `passkeys are indexed when allowed`() async throws {
        getOrganizationSettings.settingsByUserId["user"] = .mock(canStorePasskey: .allowed)

        try await sut(item: .withPasskey, identifiers: [], lastUseTime: .now)

        #expect(manager.inserted.contains { $0.isPasskey })
        #expect(!manager.removed.contains { $0.isPasskey })
    }

    @Test func `passkeys are unindexed when disabled by the organization`() async throws {
        getOrganizationSettings.settingsByUserId["user"] = .mock(canStorePasskey: .disabled)

        try await sut(item: .withPasskey, identifiers: [], lastUseTime: .now)

        #expect(!manager.inserted.contains { $0.isPasskey })
        #expect(manager.removed.contains { $0.isPasskey })
        #expect(manager.inserted.contains { $0.passwordUrl != nil })
    }

    @Test func `passkeys are indexed when the user has no organization`() async throws {
        try await sut(item: .withPasskey, identifiers: [], lastUseTime: .now)

        #expect(manager.inserted.contains { $0.isPasskey })
        #expect(!manager.removed.contains { $0.isPasskey })
    }
}

private extension ItemContent {
    static var withPasskey: ItemContent {
        var passkey = Passkey()
        passkey.keyID = "key-id"
        passkey.rpID = "example.com"
        passkey.userName = "john.doe"
        passkey.credentialID = Data("credential".utf8)
        passkey.userHandle = Data("handle".utf8)
        return ItemContent(shareId: "share", itemUuid: "uuid", userId: "user",
                           item: .random(itemId: "item"),
                           name: "Login", note: "",
                           contentData: .login(.mock(urls: ["https://example.com"], passkeys: [passkey])),
                           customFields: [],
                           simpleLoginNote: nil)
    }
}

private extension CredentialIdentity {
    var passwordUrl: String? {
        if case let .password(identity) = self {
            identity.url
        } else {
            nil
        }
    }

    var oneTimeCodeUrl: String? {
        if case let .oneTimeCode(identity) = self {
            identity.url
        } else {
            nil
        }
    }

    var isPasskey: Bool {
        if case .passkey = self {
            true
        } else {
            false
        }
    }
}
