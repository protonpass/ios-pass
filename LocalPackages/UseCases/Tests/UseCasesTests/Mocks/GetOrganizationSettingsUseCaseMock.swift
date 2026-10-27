//
// GetOrganizationSettingsUseCaseMock.swift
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

import Entities
import UseCases

/// `@unchecked Sendable`: tests set the stubs before running the code under test, which only reads them.
final class GetOrganizationSettingsUseCaseMock: GetOrganizationSettingsUseCase, @unchecked Sendable {
    /// Settings per user id. Users absent from the dictionary have no organization.
    var settingsByUserId = [String: Organization.Settings]()
    var stubbedError: (any Error)?

    func execute(userId: String?) async throws -> Organization.Settings? {
        if let stubbedError {
            throw stubbedError
        }
        guard let userId else { return nil }
        return settingsByUserId[userId]
    }
}

/// `@unchecked Sendable`: tests set the stubs before running the code under test, which only reads them.
final class ArePasskeysAllowedUseCaseMock: ArePasskeysAllowedUseCase, @unchecked Sendable {
    /// Users absent from the dictionary are allowed, mirroring the permissive default.
    var allowedByUserId = [String: Bool]()

    func callAsFunction(userId: String) async -> Bool {
        allowedByUserId[userId] ?? true
    }
}
