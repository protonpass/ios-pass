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

import Core

public protocol ArePasskeysAllowedUseCase: Sendable {
    /// Deliberately non throwing: reading the policy can hit the database and the network, and a
    /// failed read must never take down the caller. Several call sites run after destructive work
    /// (an emptied credential index, removed identities) or hold an open extension request.
    func execute(userId: String) async -> Bool
}

public extension ArePasskeysAllowedUseCase {
    func callAsFunction(userId: String) async -> Bool {
        await execute(userId: userId)
    }
}

public final class ArePasskeysAllowed: ArePasskeysAllowedUseCase {
    private let getOrganizationSettings: any GetOrganizationSettingsUseCase
    private let logger: Logger

    public init(getOrganizationSettings: any GetOrganizationSettingsUseCase,
                logManager: any LogManagerProtocol) {
        self.getOrganizationSettings = getOrganizationSettings
        logger = .init(manager: logManager)
    }

    public func execute(userId: String) async -> Bool {
        do {
            return try await getOrganizationSettings(userId: userId)?.passkeysAllowed ?? true
        } catch {
            logger.error(message: "Failed to read the passkey policy for user \(userId), defaulting to allowed",
                         error: error)
            return true
        }
    }
}
