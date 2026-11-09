//
// UpdateLoginPasswordTests.swift
// Proton Pass - Created on 29/10/2026.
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

import ClientMocks
import Entities
import EntitiesMocks
import Testing
import UseCases

@Suite(.tags(.useCase))
struct UpdateLoginPasswordTests {
    private let itemRepository = ItemRepositoryProtocolMock()

    init() {
        itemRepository.stubbedUpdateItemResult = .random()
    }

    @Test func `replaces only the password`() async throws {
        let content = loginContent(password: "old-pass",
                                   autofillUrls: [.init(url: "https://example.com", mode: .exact)])
        itemRepository.stubbedGetItemContentResult = content

        _ = try await UpdateLoginPassword(itemRepository: itemRepository)(item: content, password: "new-pass")

        let parameters = try #require(itemRepository.invokedUpdateItemParameters)
        let sent = try #require(parameters.newItemContent as? ItemContentProtobuf)
        var expected = content.protobuf
        expected.content.login.password = "new-pass"
        #expect(sent == expected)
        #expect(sent.content.login.password == "new-pass")
    }

    @Test func `fills the autofill urls of a login saved before they existed`() async throws {
        let content = loginContent(password: "old-pass")
        itemRepository.stubbedGetItemContentResult = content

        _ = try await UpdateLoginPassword(itemRepository: itemRepository)(item: content, password: "new-pass")

        let parameters = try #require(itemRepository.invokedUpdateItemParameters)
        let sent = try #require(parameters.newItemContent as? ItemContentProtobuf)
        #expect(sent.content.login.urls == ["https://example.com"])
        #expect(sent.content.login.autofillUrls.map(\.url) == ["https://example.com"])
    }

    @Test func `updates with the item's user and share`() async throws {
        let content = loginContent(password: "old-pass")
        itemRepository.stubbedGetItemContentResult = content
        var fetches: [String] = []
        itemRepository.closureGetItemContent = { [itemRepository] in
            if let fetch = itemRepository.invokedGetItemContentParameters {
                fetches.append("\(fetch.shareId)/\(fetch.itemId)")
            }
        }

        _ = try await UpdateLoginPassword(itemRepository: itemRepository)(item: content, password: "new-pass")

        #expect(fetches == ["share/item", "share/item"])
        let parameters = try #require(itemRepository.invokedUpdateItemParameters)
        #expect(parameters.userId == "user")
        #expect(parameters.shareId == "share")
        #expect(parameters.oldItem == content.item)
    }

    @Test func `returns the updated content`() async throws {
        let content = loginContent(password: "old-pass")
        let updated = loginContent(password: "new-pass")
        itemRepository.stubbedGetItemContentResult = content
        itemRepository.closureUpdateItem = { [itemRepository] in
            itemRepository.stubbedGetItemContentResult = updated
        }

        let result = try await UpdateLoginPassword(itemRepository: itemRepository)(item: content,
                                                                                   password: "new-pass")

        #expect(result == updated)
    }

    @Test func `throws when the item no longer exists`() async {
        let content = loginContent(password: "old-pass")
        itemRepository.stubbedGetItemContentResult = nil

        await #expect(throws: PassError.self) {
            try await UpdateLoginPassword(itemRepository: itemRepository)(item: content, password: "new-pass")
        }
        #expect(!itemRepository.invokedUpdateItemfunction)
    }

    @Test func `throws when the item is gone after the update`() async {
        let content = loginContent(password: "old-pass")
        itemRepository.stubbedGetItemContentResult = content
        itemRepository.closureUpdateItem = { [itemRepository] in
            itemRepository.stubbedGetItemContentResult = nil
        }

        await #expect(throws: PassError.self) {
            try await UpdateLoginPassword(itemRepository: itemRepository)(item: content, password: "new-pass")
        }
    }

    @Test func `throws when the item is not a login`() async {
        let note = ItemContent(shareId: "share", itemUuid: "uuid", userId: "user",
                               item: .random(itemId: "item"),
                               name: "Note", note: "", contentData: .note, customFields: [],
                               simpleLoginNote: nil)
        itemRepository.stubbedGetItemContentResult = note

        await #expect(throws: PassError.self) {
            try await UpdateLoginPassword(itemRepository: itemRepository)(item: note, password: "new-pass")
        }
        #expect(!itemRepository.invokedUpdateItemfunction)
    }

    @Test func `rethrows a repository update failure`() async {
        let content = loginContent(password: "old-pass")
        itemRepository.stubbedGetItemContentResult = content
        itemRepository.updateItemUserIdOldItemNewItemContentShareIdSlNoteThrowableError25 = UpdateFailure()

        await #expect(throws: UpdateFailure.self) {
            try await UpdateLoginPassword(itemRepository: itemRepository)(item: content, password: "new-pass")
        }
    }
}

private struct UpdateFailure: Error {}

private func loginContent(password: String, autofillUrls: [AutofillUrl] = []) -> ItemContent {
    ItemContent(shareId: "share", itemUuid: "uuid", userId: "user",
                item: .random(itemId: "item"),
                name: "Netflix", note: "Family account",
                contentData: .login(.mock(password: password, autofillUrls: autofillUrls)),
                customFields: [],
                simpleLoginNote: nil)
}
