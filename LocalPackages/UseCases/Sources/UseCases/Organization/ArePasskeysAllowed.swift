//
// ArePasskeysAllowed.swift
// Proton Pass - Created on 08/09/2026.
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
import Core

public protocol ArePasskeysAllowedUseCase: Sendable {
    /// Deliberately non throwing: reading the policy can hit the database and the network, and a
    /// failed read must never take down the caller. Several call sites run after destructive work
    /// (an emptied credential index, removed identities) or hold an open extension request.
    func callAsFunction(userId: String) async -> Bool
}

public struct ArePasskeysAllowed: ArePasskeysAllowedUseCase {
    private let getOrganizationSettings: any GetOrganizationSettingsUseCase
    private let logger: Logger

    public init(getOrganizationSettings: any GetOrganizationSettingsUseCase,
                logManager: any LogManagerProtocol) {
        self.getOrganizationSettings = getOrganizationSettings
        logger = .init(manager: logManager)
    }

    public func callAsFunction(userId: String) async -> Bool {
        do {
            return try await getOrganizationSettings(userId: userId)?.passkeysAllowed ?? true
        } catch {
            logger.error(message: "Failed to read the passkey policy for user \(userId), defaulting to allowed",
                         error: error)
            return true
        }
    }
}

/// Reads the stored access and organization only, never the network, for `IndexAllLoginItems`, which holds its
/// run queue while reading. A user without a stored organization counts as allowed: storing one publishes
/// `OrganizationRepository.passkeyPolicyChanges`, which reindexes.
public struct ArePasskeysAllowedLocally: ArePasskeysAllowedUseCase {
    private let localAccessDatasource: any LocalAccessDatasourceProtocol
    private let localOrganizationDatasource: any LocalOrganizationDatasourceProtocol
    private let logger: Logger

    public init(localAccessDatasource: any LocalAccessDatasourceProtocol,
                localOrganizationDatasource: any LocalOrganizationDatasourceProtocol,
                logManager: any LogManagerProtocol) {
        self.localAccessDatasource = localAccessDatasource
        self.localOrganizationDatasource = localOrganizationDatasource
        logger = .init(manager: logManager)
    }

    public func callAsFunction(userId: String) async -> Bool {
        do {
            // Same plan gate as `GetOrganizationSettings`. Without a stored access, the stored
            // organization alone decides, as only members get one.
            if let plan = try await localAccessDatasource.getAccess(userId: userId)?.access.plan,
               plan.planType != .business {
                return true
            }
            return try await localOrganizationDatasource.getOrganization(userId: userId)?
                .settings?.passkeysAllowed ?? true
        } catch {
            logger
                .error(message: "Failed to read the stored passkey policy for user \(userId), defaulting to allowed",
                       error: error)
            return true
        }
    }
}
