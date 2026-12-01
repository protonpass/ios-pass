//
// PendingAliasSynchronizerTests.swift
// Proton Pass - Created on 26/11/2026.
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
import ClientMocks
import CoreMocks
import Entities
import EntitiesMocks
import Testing

@Suite(.tags(.synchronizer))
@MainActor
struct PendingAliasSynchronizerTests {
    let accessRepository = AccessRepositoryProtocolMock()
    let aliasRepository = AliasRepositoryProtocolMock()
    let itemRepository = ItemRepositoryProtocolMock()
    let sut: PendingAliasSynchronizer

    init() {
        itemRepository.stubbedCreatePendingAliasesItemResult = []
        sut = PendingAliasSynchronizer(accessRepository: accessRepository,
                                       aliasRepository: aliasRepository,
                                       itemRepository: itemRepository,
                                       logManager: LogManagerProtocolMock())
    }

    @Test func `every page of pending aliases is created in the default share`() async throws {
        // Only the refreshed access is stubbed: reading the local one could skip aliases on a stale count
        stubAccess(.mock(defaultShareID: "Share", aliasSyncEnabled: true, pendingAliasToSync: 3))
        var pages = [page(["A", "B"], lastToken: "T1"), page(["C"], lastToken: "T2"), page([], lastToken: nil)]
        var sinceTokens: [String?] = []
        aliasRepository.closureGetPendingAliasesToSync = { [aliasRepository] in
            sinceTokens.append(aliasRepository.invokedGetPendingAliasesToSyncParameters?.since)
            aliasRepository.stubbedGetPendingAliasesToSyncResult = pages.removeFirst()
        }
        var created: [(shareId: String, names: [String: String])] = []
        itemRepository.closureCreatePendingAliasesItem = { [itemRepository] in
            guard let parameters = itemRepository.invokedCreatePendingAliasesItemParameters else { return }
            created.append((parameters.shareId, parameters.itemsContent.mapValues(\.name)))
        }

        try await sut.createPendingAliases(userId: "User")

        #expect(accessRepository.invokedRefreshAccessParameters?.userId == "User")
        #expect(sinceTokens == [nil, "T1", "T2"])
        #expect(created.map(\.shareId) == ["Share", "Share"])
        #expect(created.map(\.names) == [["A": "A@sl.test", "B": "B@sl.test"], ["C": "C@sl.test"]])
    }

    @Test(arguments: [
        UserAliasSyncData.mock(defaultShareID: "Share", aliasSyncEnabled: false, pendingAliasToSync: 3),
        .mock(defaultShareID: "Share", aliasSyncEnabled: true, pendingAliasToSync: 0),
        .mock(defaultShareID: nil, aliasSyncEnabled: true, pendingAliasToSync: 3)
    ])
    func `no alias is fetched when there is nothing to create or nowhere to create it`(
        userData: UserAliasSyncData
    ) async throws {
        stubAccess(userData)

        try await sut.createPendingAliases(userId: "User")

        #expect(!aliasRepository.invokedGetPendingAliasesToSyncfunction)
        #expect(!itemRepository.invokedCreatePendingAliasesItemfunction)
    }

    private func page(_ ids: [String], lastToken: String?) -> PaginatedPendingAliases {
        .init(total: 3,
              lastToken: lastToken,
              aliases: ids.map { .init(pendingAliasID: $0, aliasEmail: "\($0)@sl.test", aliasNote: "") })
    }

    private func stubAccess(_ userData: UserAliasSyncData) {
        accessRepository.stubbedRefreshAccessResult = .mock(access: .mock(userData: userData))
    }
}
