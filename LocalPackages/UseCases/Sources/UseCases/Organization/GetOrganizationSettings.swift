//
// GetOrganizationSettings.swift
// Proton Pass - Created on 18/03/2026.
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
import Entities

public protocol GetOrganizationSettingsUseCase: Sendable {
    /// Pass `nil` to target the current user.
    func execute(userId: String?) async throws -> Organization.Settings?
}

public extension GetOrganizationSettingsUseCase {
    func callAsFunction(userId: String? = nil) async throws -> Organization.Settings? {
        try await execute(userId: userId)
    }
}

public final class GetOrganizationSettings: GetOrganizationSettingsUseCase {
    private let accessRepository: any AccessRepositoryProtocol
    private let organizationRepository: any OrganizationRepositoryProtocol

    public init(accessRepository: any AccessRepositoryProtocol,
                organizationRepository: any OrganizationRepositoryProtocol) {
        self.accessRepository = accessRepository
        self.organizationRepository = organizationRepository
    }

    public func execute(userId: String?) async throws -> Organization.Settings? {
        let cachedAccess = if let userId {
            accessRepository.accesses.value.first { $0.userId == userId }
        } else {
            accessRepository.access.value
        }

        // Prefer the in-memory access: `getAccess` reads the database and can hit the network.
        // The extensions never publish `access`, so they always take the slow path.
        let access = if let cachedAccess {
            cachedAccess
        } else {
            try await accessRepository.getAccess(userId: userId)
        }

        guard access.access.plan.planType == .business else {
            return nil
        }
        return try await organizationRepository.getOrganization(userId: access.userId)?.settings
    }
}
