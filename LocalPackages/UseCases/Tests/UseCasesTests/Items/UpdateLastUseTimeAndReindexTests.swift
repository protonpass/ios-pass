//
// UpdateLastUseTimeAndReindexTests.swift
// Proton Pass - Created on 01/12/2026.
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

import AuthenticationServices
import Client
import ClientMocks
import CoreMocks
import Entities
import EntitiesMocks
import Foundation
import Testing
import UseCases

/// @unchecked Sendable: only touched sequentially by the single test that owns it
private final class ReindexLoginItemSpy: ReindexLoginItemUseCase, @unchecked Sendable {
    var invokedCount = 0

    func execute(item: ItemContent,
                 identifiers: [ASCredentialServiceIdentifier],
                 lastUseTime: Date) async throws {
        invokedCount += 1
    }
}

@Suite(.tags(.useCase))
struct UpdateLastUseTimeAndReindexTests {
    @Test func `still reindexes when the last use time update fails`() async throws {
        let item = ItemContent(shareId: "share", itemUuid: "uuid", userId: "user",
                               item: .random(itemId: "item"),
                               name: "Login", note: "", contentData: .login(.mock()), customFields: [],
                               simpleLoginNote: nil)
        let share = SymmetricallyEncryptedShare(encryptedContent: nil,
                                                share: .random(shareID: "share", targetType: 1))
        let localShareDatasource = LocalShareDatasourceProtocolMock()
        localShareDatasource.stubbedGetShareResult = share
        localShareDatasource.stubbedGetAllSharesVaultIdAsyncResult3 = [share]
        let itemRepository = ItemRepositoryProtocolMock()
        itemRepository.stubbedGetItemContentResult = item
        itemRepository.updateLastUseTimeUserIdItemDateThrowableError27 = URLError(.timedOut)
        let reindexLoginItem = ReindexLoginItemSpy()
        let sut = UpdateLastUseTimeAndReindex(itemRepository: itemRepository,
                                              localShareDatasource: localShareDatasource,
                                              reindexLoginItem: reindexLoginItem,
                                              logManager: LogManagerProtocolMock())

        try await sut(item: item, date: .now, identifiers: [])

        #expect(itemRepository.invokedUpdateLastUseTimeCount == 1)
        #expect(reindexLoginItem.invokedCount == 1)
    }
}
