//
// RefreshOrganization.swift
// Proton Pass - Created on 20/10/2026.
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

public struct RefreshedOrganization: Sendable {
    public let organization: Organization?
    public let passkeyPolicyChanged: Bool
}

public protocol RefreshOrganizationUseCase: Sendable {
    func callAsFunction(userId: String) async throws -> RefreshedOrganization
}

public struct RefreshOrganization: RefreshOrganizationUseCase {
    private let localDatasource: any LocalOrganizationDatasourceProtocol
    private let organizationRepository: any OrganizationRepositoryProtocol

    public init(localDatasource: any LocalOrganizationDatasourceProtocol,
                organizationRepository: any OrganizationRepositoryProtocol) {
        self.localDatasource = localDatasource
        self.organizationRepository = organizationRepository
    }

    public func callAsFunction(userId: String) async throws -> RefreshedOrganization {
        // Read the stored organization directly: `OrganizationRepository.getOrganization` falls back
        // to a refresh on a cache miss, which would make the old and new policy identical.
        let wasAllowed = try await localDatasource.getOrganization(userId: userId)?.settings?
            .passkeysAllowed ?? true
        let organization = try await organizationRepository.refreshOrganization(userId: userId)
        let isAllowed = organization?.settings?.passkeysAllowed ?? true
        return .init(organization: organization, passkeyPolicyChanged: wasAllowed != isAllowed)
    }
}
