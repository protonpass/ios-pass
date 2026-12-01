//
// PendingAliasSynchronizer.swift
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

import Core
import Entities
import Foundation

// sourcery: AutoMockable
public protocol PendingAliasSynchronizerProtocol: Sendable {
    /// Creates the items of the SimpleLogin aliases that have none yet, in the user's default share
    func createPendingAliases(userId: String) async throws
}

public struct PendingAliasSynchronizer: PendingAliasSynchronizerProtocol {
    private let accessRepository: any AccessRepositoryProtocol
    private let aliasRepository: any AliasRepositoryProtocol
    private let itemRepository: any ItemRepositoryProtocol
    private let logger: Logger

    public init(accessRepository: any AccessRepositoryProtocol,
                aliasRepository: any AliasRepositoryProtocol,
                itemRepository: any ItemRepositoryProtocol,
                logManager: any LogManagerProtocol) {
        self.accessRepository = accessRepository
        self.aliasRepository = aliasRepository
        self.itemRepository = itemRepository
        logger = .init(manager: logManager)
    }

    public func createPendingAliases(userId: String) async throws {
        logger.trace("Creating aliases for user \(userId)")
        // Refreshed because a stale local count of 0 would leave the aliases pending
        let settings = try await accessRepository.refreshAccess(userId: userId).access.userData
        guard settings.aliasSyncEnabled,
              settings.pendingAliasToSync > 0,
              let shareId = settings.defaultShareID else {
            logger.trace("Skipped creating aliases for user \(userId)")
            return
        }

        var sinceLastToken: String?

        while true {
            try Task.checkCancellation()
            let paginatedAlias = try await aliasRepository.getPendingAliasesToSync(userId: userId,
                                                                                   since: sinceLastToken)

            if paginatedAlias.aliases.isEmpty {
                break
            }

            let itemsContent = Dictionary(uniqueKeysWithValues: paginatedAlias.aliases.map { alias in
                (alias.pendingAliasID, ItemContentProtobuf(name: alias.aliasEmail,
                                                           note: "",
                                                           itemUuid: UUID().uuidString,
                                                           data: .alias,
                                                           customFields: []))
            })

            let result = try await itemRepository.createPendingAliasesItem(userId: userId,
                                                                           shareId: shareId,
                                                                           folderId: nil,
                                                                           itemsContent: itemsContent)
            logger.trace("Created \(result.count) aliases for user \(userId)")

            // Move to the next page
            sinceLastToken = paginatedAlias.lastToken
        }
    }
}
