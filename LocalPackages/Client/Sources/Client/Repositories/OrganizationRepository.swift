//
// OrganizationRepository.swift
// Proton Pass - Created on 19/03/2024.
// Copyright (c) 2024 Proton Technologies AG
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

@preconcurrency import Combine
import Core
import Entities
import Foundation

// sourcery: AutoMockable
public protocol OrganizationRepositoryProtocol: Sendable {
    /// Emits the id of a user whose effective passkey policy (`Organization.Settings.passkeysAllowed`,
    /// a missing organization counting as allowed) changed while refreshing their organization
    var passkeyPolicyChanges: PassthroughSubject<String, Never> { get }

    /// Get from local, refresh if not exist
    /// Could be nil if the user is not in business plan
    func getOrganization(userId: String) async throws -> Organization?

    /// Refresh and save to local database
    /// Could be nil if the user is not in business plan, in which case the stored organization is removed
    @discardableResult
    func refreshOrganization(userId: String) async throws -> Organization?

    func getOrganizationKeys(userId: String) async throws -> OrganizationKey
}

public actor OrganizationRepository: OrganizationRepositoryProtocol {
    private let localDatasource: any LocalOrganizationDatasourceProtocol
    private let remoteDatasource: any RemoteOrganizationDatasourceProtocol
    private let logger: Logger

    private var organizationKeyCache: OrganizationKey?

    public nonisolated let passkeyPolicyChanges: PassthroughSubject<String, Never> = .init()

    public init(localDatasource: any LocalOrganizationDatasourceProtocol,
                remoteDatasource: any RemoteOrganizationDatasourceProtocol,
                logManager: any LogManagerProtocol) {
        self.localDatasource = localDatasource
        self.remoteDatasource = remoteDatasource
        logger = .init(manager: logManager)
    }
}

public extension OrganizationRepository {
    func getOrganization(userId: String) async throws -> Organization? {
        logger.trace("Getting organization for userId \(userId)")
        if let organization = try await localDatasource.getOrganization(userId: userId) {
            logger.info("Found local organization for userId \(userId)")
            return organization
        }

        logger.trace("Found no local organization for userId \(userId)")
        return try await refreshOrganization(userId: userId)
    }

    func refreshOrganization(userId: String) async throws -> Organization? {
        logger.trace("Refreshing organization for userId \(userId)")
        // Only decides whether to publish a policy change, so a failed read must not block the refresh
        let wasPasskeysAllowed: Bool
        do {
            wasPasskeysAllowed = try await localDatasource.getOrganization(userId: userId)?
                .settings?.passkeysAllowed ?? true
        } catch {
            logger.error(message: "Failed to read the stored organization of userId \(userId)", error: error)
            wasPasskeysAllowed = true
        }
        let organization = try await remoteDatasource.getOrganization(userId: userId)
        if let organization {
            logger.trace("Refreshed organization for userId \(userId). Upserting to local database.")
            try await localDatasource.upsertOrganization(organization, userId: userId)
            logger.trace("Refreshed organization for userId \(userId). Upserted to local database.")
        } else {
            logger.info("Refreshed and found no organization for suserId \(userId)")
            try await localDatasource.removeOrganization(userId: userId)
        }
        if (organization?.settings?.passkeysAllowed ?? true) != wasPasskeysAllowed {
            logger.info("Passkey policy changed for userId \(userId)")
            passkeyPolicyChanges.send(userId)
        }
        return organization
    }

    func getOrganizationKeys(userId: String) async throws -> OrganizationKey {
        logger.trace("Getting organization key for userId \(userId)")
        if let key = organizationKeyCache {
            logger.info("Found cached organization key for userId \(userId)")
            return key
        }

        logger.trace("Found no cached organization key for userId \(userId)")
        let key = try await remoteDatasource.getOrganizationKey(userId: userId)
        logger.trace("Caching organization key for userId \(userId).")
        organizationKeyCache = key
        return key
    }
}
