//
// IndexAllLoginItems.swift
// Proton Pass - Created on 03/08/2023.
// Copyright (c) 2023 Proton Technologies AG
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
import Core
import Entities
import Foundation

/// Empty credential database and index all existing login items.
public protocol IndexAllLoginItemsUseCase: Sendable {
    @concurrent
    func callAsFunction() async throws
}

public struct IndexAllLoginItems: Sendable, IndexAllLoginItemsUseCase {
    private let userManager: any UserManagerProtocol
    private let itemRepository: any ItemRepositoryProtocol
    private let shareRepository: any ShareRepositoryProtocol
    private let credentialManager: any CredentialManagerProtocol
    private let mapLoginItem: any MapLoginItemUseCase
    private let arePasskeysAllowed: any ArePasskeysAllowedUseCase
    private let symmetricKeyProvider: any SymmetricKeyProvider
    private let logger: Logger

    public init(userManager: any UserManagerProtocol,
                itemRepository: any ItemRepositoryProtocol,
                shareRepository: any ShareRepositoryProtocol,
                credentialManager: any CredentialManagerProtocol,
                mapLoginItem: any MapLoginItemUseCase,
                arePasskeysAllowed: any ArePasskeysAllowedUseCase,
                symmetricKeyProvider: any SymmetricKeyProvider,
                logManager: any LogManagerProtocol) {
        self.userManager = userManager
        self.itemRepository = itemRepository
        self.shareRepository = shareRepository
        self.credentialManager = credentialManager
        self.mapLoginItem = mapLoginItem
        self.arePasskeysAllowed = arePasskeysAllowed
        self.symmetricKeyProvider = symmetricKeyProvider
        logger = .init(manager: logManager)
    }

    @concurrent
    public func callAsFunction() async throws {
        try await Self.queue.run {
            try await index()
        }
    }
}

private extension IndexAllLoginItems {
    /// Overlapping runs interleave on the shared credential store: one that read a policy before an
    /// organization refresh can empty and refill it after a run that applied the new one.
    /// Static because each DI resolution builds a new instance.
    static let queue = SerialRunQueue()

    func index() async throws {
        let start = Date()
        logger.trace("Indexing all login items")

        guard await credentialManager.isAutoFillEnabled else {
            logger.trace("Skipped indexing all login items. AutoFill not enabled")
            return
        }

        let userIds = userManager.allUserAccounts.value.map(\.user.ID)
        // Read before emptying the store so the index stays empty only for the time the items take
        let passkeysAllowedByUser = await withTaskGroup(of: (String, Bool).self) { group in
            for userId in userIds {
                group.addTask { await (userId, arePasskeysAllowed(userId: userId)) }
            }
            var result = [String: Bool]()
            for await (userId, allowed) in group {
                result[userId] = allowed
            }
            return result
        }

        try await credentialManager.removeAllCredentials()

        // Step 1: collect the autofillable vaults of every user, keeping the most permissive duplicate
        let allUsersSharesIds = try await withThrowingTaskGroup(of: [String].self) { group in
            for userId in userIds {
                group.addTask {
                    let encryptedShares = try await shareRepository.getShares(userId: userId)
                    return encryptedShares.compactMap { encryptedShare in
                        guard encryptedShare.share.canAutoFill,
                              !encryptedShare.share.hidden else {
                            return nil
                        }
                        return encryptedShare.share.id
                    }
                }
            }
            var result = Set<String>()
            for try await shareIds in group {
                result.formUnion(shareIds)
            }
            return result
        }

        // Step 2: fetch all the items related to the applicable vaults
        // Items stay grouped by user because the passkey policy is per organization
        let itemsByUser = try await withThrowingTaskGroup(of: UserItems.self) { group in
            for userId in userIds {
                group.addTask {
                    let items = try await filterItems(userId: userId,
                                                      applicableSharesIds: allUsersSharesIds)
                    return .init(items: items,
                                 passkeysAllowed: passkeysAllowedByUser[userId] ?? true)
                }
            }
            var result = [UserItems]()
            for try await userItems in group {
                result.append(userItems)
            }
            return result
        }

        // Step 3: index the fetched items
        let symmetricKey = try await symmetricKeyProvider.getSymmetricKey()
        let credentials = try itemsByUser.flatMap { userItems in
            try userItems.items.flatMap {
                try mapLoginItem(item: $0,
                                 symmetricKey: symmetricKey,
                                 includePasskeys: userItems.passkeysAllowed)
            }
        }
        try await credentialManager.insert(credentials: credentials)

        let time = Date().timeIntervalSince(start)
        let priority = Task.currentPriority.debugDescription
        let itemCount = "\(itemsByUser.map(\.items.count).reduce(0, +)) login items"
        let userCount = "\(userIds.count) users"
        let timeCount = "\(time) seconds with priority \(priority)"
        logger.info("Indexed \(itemCount) from \(userCount) in \(timeCount)")
    }

    struct UserItems: Sendable {
        let items: [SymmetricallyEncryptedItem]
        let passkeysAllowed: Bool
    }

    func filterItems(userId: String,
                     applicableSharesIds: Set<String>) async throws -> [SymmetricallyEncryptedItem] {
        let items = try await itemRepository.getActiveLogInItems(userId: userId)
        logger.trace("Found \(items.count) active login items")

        return items.filter { applicableSharesIds.contains($0.shareId) }
    }
}

/// Runs `operation` in the caller's task, so cancelling the caller cancels the run.
/// A finishing run hands its turn straight to the oldest waiter.
private actor SerialRunQueue {
    private var isRunning = false
    private var waiters = [CheckedContinuation<Void, Never>]()

    func run(_ operation: @Sendable () async throws -> Void) async throws {
        if isRunning {
            await withCheckedContinuation { waiters.append($0) }
        } else {
            isRunning = true
        }
        defer {
            if waiters.isEmpty {
                isRunning = false
            } else {
                waiters.removeFirst().resume()
            }
        }
        try await operation()
    }
}
