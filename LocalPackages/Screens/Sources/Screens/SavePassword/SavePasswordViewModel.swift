//
// SavePasswordViewModel.swift
// Proton Pass - Created on 29/10/2026.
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

import Client
import Core
import Entities
import Foundation

@Observable
final class SavePasswordViewModel {
    let request: PasswordSaveRequest
    let users: [UserUiModel]
    var selectedUser: UserUiModel?
    private(set) var matches: FetchableObject<[ItemUiModel]> = .fetching

    @ObservationIgnored
    private let loadMatches: (UserUiModel) async throws -> [ItemUiModel]

    init(request: PasswordSaveRequest,
         users: [UserUiModel],
         selectedUser: UserUiModel,
         loadMatches: @escaping (UserUiModel) async throws -> [ItemUiModel]) {
        self.request = request
        self.users = users
        self.selectedUser = selectedUser
        self.loadMatches = loadMatches
    }

    var serviceName: String {
        request.website.flatMap { URL(string: $0)?.host } ?? request.serviceIdentifier.identifier
    }

    var newItemThumbnail: ItemThumbnailData {
        let initials = request.proposedTitle.initials()
        if let website = request.website {
            return .favIcon(type: .login, url: website, initials: initials)
        }
        return .initials(type: .login, initials: initials)
    }

    func reloadMatches() async {
        guard let selectedUser else { return }
        matches = .fetching
        do {
            let items = try await loadMatches(selectedUser)
            // A newer account selection cancels this load and owns the result
            guard !Task.isCancelled else { return }
            matches = .fetched(items)
        } catch {
            guard !Task.isCancelled else { return }
            matches = .error(error)
        }
    }
}
