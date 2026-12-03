//
//
// UserPermissionViewModel.swift
// Proton Pass - Created on 20/07/2023.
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
//

import Client
import DIComposition
import Entities
import FactoryKit
import Foundation

@Observable
@MainActor
final class UserPermissionViewModel {
    private(set) var selectedUserRole: ShareRole = .read
    private(set) var invites = [InviteRecommendationType: ShareRole]()
    private(set) var canContinue = false
    private(set) var currentUserEmail: String?
    var viewersCanSeePasswords = true {
        didSet { shareInviteService.setViewersCanSeePasswords(viewersCanSeePasswords) }
    }

    private let setShareInviteRole = dependency(\UseCasesContainer.setShareInviteRole)
    private let shareInviteService = dependency(\ServiceContainer.shareInviteService)
    private let userManager = dependency(\ServiceContainer.userManager)
    private let getFeatureFlagStatus = dependency(\UseCasesContainer.getFeatureFlagStatus)

    var managerAsAdmin: Bool {
        getFeatureFlagStatus(for: FeatureFlagType.passRenameAdminToManager)
    }

    var showsAccessSettings: Bool {
        getFeatureFlagStatus(for: FeatureFlagType.passShareWithHiddenPassword) && invites.values.includesViewer
    }

    var hasMixedRoles: Bool {
        Set(invites.values).count > 1
    }

    var hasOnlyOneInvite: Bool {
        invites.count == 1
    }

    var isItemSharing: Bool {
        shareInviteService.currentSelectedElement.value?.isItem ?? false
    }

    init() {
        viewersCanSeePasswords = shareInviteService.viewersCanSeePasswords
        for invite in shareInviteService.getAllInvites() {
            invites[invite] = .read
            setShareInviteRole(with: invites)
        }
        canContinue = true
    }

    func setUp() async {
        if let userData = try? await userManager.getActiveUserData() {
            currentUserEmail = userData.user.email
        }
    }

    func updateRole(for invite: InviteRecommendationType, with newRole: ShareRole) {
        invites[invite] = newRole
        setShareInviteRole(with: invites)
        if hasOnlyOneInvite {
            selectedUserRole = newRole
        }
    }

    func setRoleForAll(with role: ShareRole) {
        for (invite, _) in invites {
            invites[invite] = role
        }
        setShareInviteRole(with: invites)
    }
}
