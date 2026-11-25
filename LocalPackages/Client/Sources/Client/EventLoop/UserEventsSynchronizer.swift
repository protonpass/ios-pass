//
// UserEventsSynchronizer.swift
// Proton Pass - Created on 16/05/2025.
// Copyright (c) 2025 Proton Technologies AG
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

public struct UserEventsSyncResult: OptionSet, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let dataUpdated = Self(rawValue: 1 << 0)
    public static let invitesChanged = Self(rawValue: 1 << 1)
    public static let refreshUser = Self(rawValue: 1 << 2)
    public static let fullRefreshNeeded = Self(rawValue: 1 << 3)
    public static let groupInvitesChanged = Self(rawValue: 1 << 4)
}

public protocol UserEventsSynchronizerProtocol: Sendable {
    func sync(userId: String, readOnly: Bool) async throws -> UserEventsSyncResult
}

extension UserEventsSynchronizerProtocol {
    func sync(userId: String, readOnly: Bool = false) async throws -> UserEventsSyncResult {
        try await sync(userId: userId, readOnly: readOnly)
    }
}

public final class UserEventsSynchronizer: UserEventsSynchronizerProtocol {
    private let localUserEventIdDatasource: any LocalUserEventIdDatasourceProtocol
    private let remoteUserEventsDatasource: any RemoteUserEventsDatasourceProtocol
    private let itemRepository: any ItemRepositoryProtocol
    private let shareRepository: any ShareRepositoryProtocol
    private let accessRepository: any AccessRepositoryProtocol
    private let inviteRepository: any FullInviteRepositoryProtocol
    private let aliasRepository: any AliasRepositoryProtocol
    private let folderRepository: any FolderRepositoryProtocol
    private let passMonitorRepository: any PassMonitorRepositoryProtocol
    private let simpleLoginNoteSynchronizer: any SimpleLoginNoteSynchronizerProtocol
    private let organizationRepository: any OrganizationRepositoryProtocol
    private let logger: Logger
    private let maxPerRoundFetchCycle = 10
    private let maxConcurrentItemRefreshes = 20
    private let maxConcurrentShareCreations = 10

    public init(localUserEventIdDatasource: any LocalUserEventIdDatasourceProtocol,
                remoteUserEventsDatasource: any RemoteUserEventsDatasourceProtocol,
                itemRepository: any ItemRepositoryProtocol,
                shareRepository: any ShareRepositoryProtocol,
                accessRepository: any AccessRepositoryProtocol,
                inviteRepository: any FullInviteRepositoryProtocol,
                folderRepository: any FolderRepositoryProtocol,
                aliasRepository: any AliasRepositoryProtocol,
                passMonitorRepository: any PassMonitorRepositoryProtocol,
                organizationRepository: any OrganizationRepositoryProtocol,
                simpleLoginNoteSynchronizer: any SimpleLoginNoteSynchronizerProtocol,
                logManager: any LogManagerProtocol) {
        self.localUserEventIdDatasource = localUserEventIdDatasource
        self.remoteUserEventsDatasource = remoteUserEventsDatasource
        self.itemRepository = itemRepository
        self.shareRepository = shareRepository
        self.accessRepository = accessRepository
        self.inviteRepository = inviteRepository
        self.aliasRepository = aliasRepository
        self.folderRepository = folderRepository
        self.simpleLoginNoteSynchronizer = simpleLoginNoteSynchronizer
        self.passMonitorRepository = passMonitorRepository
        self.organizationRepository = organizationRepository
        logger = .init(manager: logManager)
    }
}

public extension UserEventsSynchronizer {
    func sync(userId: String, readOnly: Bool) async throws -> UserEventsSyncResult {
        logger.trace("Syncing user events for user \(userId)")
        guard let lastEventId = try await localUserEventIdDatasource.getLastEventId(userId: userId) else {
            logger.warning("No local user event ID for user \(userId). Force full refresh.")
            return [.fullRefreshNeeded]
        }

        let userSyncResult = try await parseUserEvents(userId: userId,
                                                       lastEventId: lastEventId,
                                                       readOnly: readOnly)
        logger.info("Finished syncing with user events for user \(userId)")
        return userSyncResult
    }
}

private extension UserEventsSynchronizer {
    func parseUserEvents(userId: String,
                         lastEventId: String,
                         readOnly: Bool) async throws -> UserEventsSyncResult {
        var result: UserEventsSyncResult = []
        var currentCycle = 0

        var lastEventId = lastEventId
        while currentCycle <= maxPerRoundFetchCycle {
            let events = try await remoteUserEventsDatasource.getUserEvents(userId: userId,
                                                                            lastEventId: lastEventId)
            // This is implemented for autofill to not loose any events as we do not process users events in case
            // of full sync in autofill
            if readOnly, events.fullRefresh {
                result.insert(.fullRefreshNeeded)
                return result
            }

            try await process(events: events, for: userId)

            // Combine flags using OptionSet
            if events.dataUpdated {
                result.insert(.dataUpdated)
            }
            if events.invitesChanged != nil {
                result.insert(.invitesChanged)
            }
            if events.groupInvitesChanged != nil {
                result.insert(.groupInvitesChanged)
            }
            if events.refreshUser {
                result.insert(.refreshUser)
            }
            if events.fullRefresh {
                result.insert(.fullRefreshNeeded)
            }

            try await localUserEventIdDatasource.upsertLastEventId(userId: userId,
                                                                   lastEventId: events.lastEventID)
            lastEventId = events.lastEventID

            guard events.eventsPending else { break }
            currentCycle += 1
        }

        return result
    }

    /// All todos need to be done in upcoming MRs for group invites and folders
    func process(events: UserEvents, for userId: String) async throws {
        async let serializedParsing: () = serializeCreationUpdateParsing(events: events, for: userId)
        async let deletedItems: () = processDeletedItems(events.itemsDeleted, userId: userId)
        async let aliasNotesChanged: () = processAliasNoteChangedItems(events.aliasNoteChanged, userId: userId)
        async let updatedShares: () = processUpdatedShares(events.sharesUpdated, userId: userId)
        async let deletedShares: () = processDeletedShares(events.sharesDeleted, userId: userId)
        async let foldersDeleted: () = processDeletedFolder(events.foldersDeleted, userId: userId)
        async let invites: () = processUserInviteChanges(events.invitesChanged, userId: userId)
        async let groupInvites: () = processGroupInviteChanges(events.groupInvitesChanged, userId: userId)
        async let newShareWithInvites: () = processNewShareWithInviteChanges(events.sharesWithInvitesToCreate,
                                                                             userId: userId)

        async let pendingAliasToCreate: () = processPendingAliasToCreateChanged(events.pendingAliasToCreateChanged,
                                                                                userId: userId)
        async let breachUpdate: () = processBreachesChanges(events.breachUpdate ?? events.breachesChanged.first)
        async let organizationUpdate: () = processOrgaChanges(events.organizationInfoChanged, userId: userId)
        async let userChange: () = processUserChanged(events.refreshUser, userId: userId)

        _ = try await (serializedParsing,
                       deletedItems,
                       aliasNotesChanged,
                       updatedShares,
                       deletedShares,
                       pendingAliasToCreate,
                       userChange,
                       invites,
                       groupInvites,
                       foldersDeleted,
                       newShareWithInvites,
                       breachUpdate,
                       organizationUpdate)
    }

    /// We must add some serialisation logic for all share / folder / item creation or update as we will need to
    /// rely on a tree of decryption keys in the futur
    /// Will have an update on the key decryption process
    func serializeCreationUpdateParsing(events: UserEvents, for userId: String) async throws {
        try await processCreatedShares(events.sharesCreated, userId: userId)
        try await processUpdatedFolder(events.foldersUpdated, userId: userId)
        try await processUpdatedItems(events.itemsUpdated, userId: userId)
    }

    func processUpdatedFolder(_ updatedFolders: [FolderEvent], userId: String) async throws {
        guard !updatedFolders.isEmpty else {
            logger.trace("No updated folders for user \(userId)")
            return
        }
        logger.trace("Refreshing \(updatedFolders.count) updated folder for user \(userId)")
        try await folderRepository.refreshFolders(userId: userId, foldersIds: updatedFolders)
    }

    func processDeletedFolder(_ deletedFolders: [FolderEvent], userId: String) async throws {
        guard !deletedFolders.isEmpty else {
            logger.trace("No deleted folders for user \(userId)")
            return
        }
        logger.trace("Deleting \(deletedFolders.count) folders for user \(userId)")
        try await folderRepository.deleteLocal(folders: deletedFolders, userId: userId)
    }

    func processUpdatedItems(_ updatedItems: [ItemEvent], userId: String) async throws {
        guard !updatedItems.isEmpty else {
            logger.trace("No updated items for user \(userId)")
            return
        }
        logger.trace("Refreshing \(updatedItems.count) updated items for user \(userId)")

        for batch in updatedItems.chunked(into: maxConcurrentItemRefreshes) {
            try await withThrowingTaskGroup(of: Void.self) { taskGroup in
                for updatedItem in batch {
                    taskGroup.addTask { [self] in
                        try await skippingGoneResource("item \(updatedItem.itemID) of share \(updatedItem.shareID)") {
                            try await itemRepository.refreshItem(userId: userId,
                                                                 shareId: updatedItem.shareID,
                                                                 itemId: updatedItem.itemID,
                                                                 eventToken: updatedItem.eventToken)
                        }
                    }
                }
                try await taskGroup.waitForAll()
            }
        }
    }

    func processDeletedItems(_ deletedItems: [ItemEvent], userId: String) async throws {
        guard !deletedItems.isEmpty else {
            logger.trace("No deleted items for user \(userId)")
            return
        }
        logger.trace("Deleting \(deletedItems.count) items for user \(userId)")
        try await itemRepository.deleteItemsLocally(items: deletedItems)
    }

    func processAliasNoteChangedItems(_ events: [ItemEvent],
                                      userId: String) async throws {
        guard !events.isEmpty else {
            logger.trace("No alias note changed for user \(userId)")
            return
        }
        logger.trace("Syncing SL note for \(events.count) items for user \(userId)")
        _ = try await simpleLoginNoteSynchronizer.syncAliases(userId: userId, aliases: events)
    }

    func processUpdatedShares(_ updatedShares: [ShareEvent], userId: String) async throws {
        guard !updatedShares.isEmpty else {
            logger.trace("No updated shares for user \(userId)")
            return
        }
        logger.trace("Refreshing \(updatedShares.count) shares for user \(userId)")

        for batch in updatedShares.chunked(into: maxConcurrentItemRefreshes) {
            try await withThrowingTaskGroup(of: Void.self) { taskGroup in
                for updatedShare in batch {
                    taskGroup.addTask { [self] in
                        try await skippingGoneResource("share \(updatedShare.shareID)") {
                            _ = try await shareRepository.refreshShare(userId: userId,
                                                                       shareId: updatedShare.shareID,
                                                                       eventToken: updatedShare.eventToken)
                        }
                    }
                }
                try await taskGroup.waitForAll()
            }
        }
    }

    func processCreatedShares(_ createdShares: [ShareEvent], userId: String) async throws {
        guard !createdShares.isEmpty else {
            logger.trace("No shares to create for user \(userId)")
            return
        }
        logger.trace("Creating \(createdShares.count) shares for user \(userId)")

        for batch in createdShares.chunked(into: maxConcurrentShareCreations) {
            try await withThrowingTaskGroup(of: Void.self) { taskGroup in
                for newShare in batch {
                    taskGroup.addTask { [self] in
                        try await skippingGoneResource("share \(newShare.shareID)") {
                            let share = try await shareRepository.refreshShare(userId: userId,
                                                                               shareId: newShare.shareID,
                                                                               eventToken: newShare.eventToken)
                            if share.shareType == .vault {
                                try await folderRepository.refreshFolders(userId: userId,
                                                                          shareId: newShare.shareID)
                            }
                            try await itemRepository.refreshItems(userId: userId, shareId: newShare.shareID)
                        }
                    }
                }
                try await taskGroup.waitForAll()
            }
        }
    }

    /// The event cursor only advances once the whole batch is applied, so a share or item deleted or made
    /// inaccessible after the event (its deletion is in the same batch or a later page) would otherwise make the
    /// batch replay forever. Gone folders are skipped by `FolderRepository`, gone SL note shares by
    /// `SimpleLoginNoteSynchronizer`. Shares not stored locally, such as personal access token shares, are
    /// skipped too.
    func skippingGoneResource(_ resource: String,
                              file: String = #file,
                              function: String = #function,
                              line: UInt = #line,
                              column: UInt = #column,
                              _ operation: () async throws -> Void) async throws {
        do {
            try await operation()
        } catch PassError.shareNotFoundInLocalDB {
            logger.warning("Skipping \(resource), its share is not stored locally",
                           file: file,
                           function: function,
                           line: line,
                           column: column)
        } catch {
            guard let apiError = error.asPassApiError, apiError.isInaccessibleResource else { throw error }
            logger.warning("Skipping \(resource), it is gone (API code \(apiError.rawValue))",
                           file: file,
                           function: function,
                           line: line,
                           column: column)
        }
    }

    func processDeletedShares(_ deletedShares: [ShareEvent], userId: String) async throws {
        guard !deletedShares.isEmpty else {
            logger.trace("No deleted shares for user \(userId)")
            return
        }
        logger.trace("Deleting \(deletedShares.count) shares for user \(userId)")

        for batch in deletedShares.chunked(into: maxConcurrentItemRefreshes) {
            try await withThrowingTaskGroup(of: Void.self) { taskGroup in
                for share in batch {
                    taskGroup.addTask { [shareRepository, itemRepository, userId] in
                        async let deleteShare: Void = shareRepository.deleteShareLocally(userId: userId,
                                                                                         shareId: share.shareID)
                        async let deleteItems: Void = itemRepository.deleteAllItemsLocally(shareId: share.shareID)
                        _ = try await (deleteShare, deleteItems)
                    }
                }
                try await taskGroup.waitForAll()
            }
        }
    }

    func processUserInviteChanges(_ event: ChangeEvent?,
                                  userId: String) async throws {
        guard let event else {
            logger.trace("No user invite changes for user \(userId)")
            return
        }
        try await inviteRepository.refreshSpecificInvites(userId: userId,
                                                          refreshInviteType: .user(token: event.eventToken))
    }

    func processGroupInviteChanges(_ event: ChangeEvent?,
                                   userId: String) async throws {
        guard let event else {
            logger.trace("No group invite changes for user \(userId)")
            return
        }
        try await inviteRepository.refreshSpecificInvites(userId: userId,
                                                          refreshInviteType: .group(token: event.eventToken))
    }

    func processBreachesChanges(_ event: ChangeEvent?) async throws {
        guard event != nil else {
            logger.trace("No breaches changes for user")
            return
        }
        _ = try await passMonitorRepository.refreshUserBreaches()
    }

    func processOrgaChanges(_ event: ChangeEvent?, userId: String) async {
        guard event != nil else {
            logger.trace("No organizations changes for user")
            return
        }
        // Not rethrown: a failure would replay the whole batch on every loop,
        // and the app refreshes the organization again on launch and foreground.
        do {
            _ = try await organizationRepository.refreshOrganization(userId: userId)
        } catch {
            logger.error(message: "Failed to refresh organization of user \(userId)", error: error)
        }
    }

    func processNewShareWithInviteChanges(_ events: [ShareEvent],
                                          userId: String) async throws {
        guard !events.isEmpty else {
            logger.trace("No shares with invite changes for user \(userId)")
            return
        }

        for batch in events.chunked(into: maxConcurrentShareCreations) {
            try await withThrowingTaskGroup(of: Void.self) { taskGroup in
                for event in batch {
                    taskGroup.addTask { [self] in
                        let shareId = event.shareID
                        try await skippingGoneResource("new user invites of share \(shareId)") {
                            let pendingInvites = try await inviteRepository.getAllPendingInvites(userId: userId,
                                                                                                 shareId: shareId)
                            try await inviteRepository.sendNewShareInvites(userId: userId,
                                                                           shareId: shareId,
                                                                           newShareInvites: pendingInvites
                                                                               .newUserInvites)
                        }
                    }
                }
                try await taskGroup.waitForAll()
            }
        }
    }

    func processPendingAliasToCreateChanged(_ event: ChangeEvent?,
                                            userId: String) async throws {
        guard event != nil else {
            logger.trace("No aliases to create for user \(userId)")
            return
        }
        logger.trace("Creating aliases for user \(userId)")
        let settings = try await accessRepository.getAccess(userId: userId).access.userData
        guard settings.aliasSyncEnabled,
              settings.pendingAliasToSync > 0,
              let shareId = settings.defaultShareID else {
            logger.trace("Skipped creating aliases for user \(userId)")
            return
        }

        var sinceLastToken: String?

        while true {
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

    func processUserChanged(_ refreshUser: Bool, userId: String) async throws {
        guard refreshUser else {
            logger.trace("No updates for user \(userId)")
            return
        }
        try await accessRepository.refreshAccess(userId: userId)
    }
}
