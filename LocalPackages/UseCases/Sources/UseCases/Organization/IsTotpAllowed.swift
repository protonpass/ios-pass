//
// IsTotpAllowed.swift
// Proton Pass - Created on 16/11/2026.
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

public protocol IsTotpAllowedUseCase: Sendable {
    /// Non throwing: a failed read counts as allowed, like `ArePasskeysAllowedUseCase`.
    func callAsFunction(userId: String) async -> Bool
}

/// Reads the stored organization only, never the network.
public struct IsTotpAllowed: IsTotpAllowedUseCase {
    private let localOrganizationDatasource: any LocalOrganizationDatasourceProtocol
    private let logger: Logger

    public init(localOrganizationDatasource: any LocalOrganizationDatasourceProtocol,
                logManager: any LogManagerProtocol) {
        self.localOrganizationDatasource = localOrganizationDatasource
        logger = .init(manager: logManager)
    }

    public func callAsFunction(userId: String) async -> Bool {
        do {
            let organization = try await localOrganizationDatasource.getOrganization(userId: userId)
            return organization?.settings?.totpAllowed ?? true
        } catch {
            logger
                .error(message: "Failed to read the stored TOTP policy for user \(userId), defaulting to allowed",
                       error: error)
            return true
        }
    }
}
