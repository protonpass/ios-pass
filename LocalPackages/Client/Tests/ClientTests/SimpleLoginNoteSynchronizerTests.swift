//
// SimpleLoginNoteSynchronizerTests.swift
// Proton Pass - Created on 13/11/2026.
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


@testable import Client
import ClientMocks
import CoreMocks
import Entities
import EntitiesMocks
import ProtonCoreNetworking
import Testing

@Suite(.tags(.synchronizer))
struct SimpleLoginNoteSynchronizerTests {
    let remoteDatasource = RemoteAliasDatasourceProtocolMock()
    let itemRepository = ItemRepositoryProtocolMock()
    let aliases: [SymmetricallyEncryptedItem] = [.random(shareId: "A"), .random(shareId: "B"), .random(shareId: "C")]
    let sut: SimpleLoginNoteSynchronizer

    init() {
        itemRepository.stubbedGetItemsIdsAsyncResult6 = aliases
        remoteDatasource.stubbedGetAliasDetailsUserIdItemsAsyncResult3 = []
        sut = SimpleLoginNoteSynchronizer(remoteDatasource: remoteDatasource,
                                          itemRepository: itemRepository,
                                          logManager: LogManagerProtocolMock())
    }

    @Test(arguments: [PassApiError.disabledShare, .itemDoesNotExist])
    func `a gone share does not stop the notes of the other shares from syncing`(code: PassApiError) async throws {
        remoteDatasource.closureGetAliasDetailsUserIdItemsAsync3 = { [remoteDatasource] in
            remoteDatasource.getAliasDetailsUserIdItemsThrowableError3 = apiError(code)
        }

        _ = try await sut.syncAliases(userId: "User", aliases: aliases)

        #expect(remoteDatasource.invokedGetAliasDetailsUserIdItemsAsyncCount3 == 3)
        #expect(itemRepository.invokedUpdateCachedAliasInfoCount == 1)
    }

    @Test func `any other alias details error fails the sync`() async throws {
        remoteDatasource.getAliasDetailsUserIdItemsThrowableError3 = apiError(.notAllowed)

        await #expect(throws: ResponseError.self) {
            try await sut.syncAliases(userId: "User", aliases: aliases)
        }
        #expect(!itemRepository.invokedUpdateCachedAliasInfofunction)
    }
}
