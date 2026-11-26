//
// ShareElementViewModel.swift
// Proton Pass - Created on 10/10/2023.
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

import Client
import DIComposition
import Entities
import FactoryKit
import Foundation
import ProtonCoreUIFoundations
import Screens
import UIKit

@MainActor
final class ShareElementViewModel: ObservableObject {
    @Published private(set) var isFreeUser = true
    @Published private(set) var itemSharingAllowed = true
    @Published private(set) var organizationAllowsPublicLinks = true
    @Published private(set) var planAllowsPublicLinks = false

    let share: Share
    let itemContent: ItemContent

    private let router = dependency(\RouterContainer.mainUIKitSwiftUIRouter)
    private let setShareInviteVault = dependency(\UseCasesContainer.setShareInviteVault)
    private let upgradeChecker = dependency(\ServiceContainer.upgradeChecker)
    private let accessRepository = dependency(\RepositoryContainer.accessRepository)
    @LazyInjected(\RepositoryContainer.shareRepository) private var shareRepository
    @LazyInjected(\ServiceContainer.userManager) var userManager
    @LazyInjected(\RepositoryContainer.organizationRepository)
    private var organizationRepository

    weak var sheetPresentation: UISheetPresentationController?

    var isShared: Bool {
        share.shared || itemContent.shared
    }

    var showSecureLinkCreation: Bool {
        !itemContent.isAlias && share.shareRole == .manager
    }

    init(share: Share, itemContent: ItemContent) {
        self.share = share
        self.itemContent = itemContent
        applyOrganizationSettings()
        checkIfFreeUser()
    }

    func secureLinkSharing() {
        router.present(for: .createSecureLink(itemContent, share))
    }

    func manageAccess() {
        router.present(for: .manageSharedShare(.item(share, itemContent), .topMost))
    }

    func checkIfFreeUser() {
        Task { [weak self] in
            guard let self else { return }
            do {
                isFreeUser = try await upgradeChecker.isFreeUser()
                planAllowsPublicLinks = try await accessRepository.getPlan(userId: nil).publicLinkCreationAllowed
            } catch {
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func upsell(entryPoint: UpsellEntry) {
        router.present(for: .upselling(entryPoint.defaultConfiguration))
    }

    func shareItem() {
        Task {
            do {
                guard let share = try await shareRepository.getShare(shareId: itemContent.shareId) else {
                    throw PassError.sharing(.failedToInvite)
                }

                await setShareInviteVault(with: .item(item: itemContent, share: share))
                router.present(for: .sharingFlow(.topMost))
            } catch {
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func updateSheetHeight(_ height: CGFloat) {
        guard let sheetPresentation else {
            return
        }
        let custom = UISheetPresentationController.Detent.custom { _ in
            CGFloat(height)
        }
        sheetPresentation.animateChanges {
            sheetPresentation.detents = [custom]
        }
    }
}

private extension ShareElementViewModel {
    func applyOrganizationSettings() {
        Task { [weak self] in
            guard let self else { return }
            do {
                let userId = try await userManager.getActiveUserId()
                let organization = try await organizationRepository.getOrganization(userId: userId)
                guard let settings = organization?.settings else { return }
                itemSharingAllowed = settings.itemShareMode == .enabled
                organizationAllowsPublicLinks = settings.publicLinkMode == .enabled
            } catch {
                router.display(element: .displayErrorBanner(error))
            }
        }
    }
}
