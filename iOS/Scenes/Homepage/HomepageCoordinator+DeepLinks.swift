//
// HomepageCoordinator+DeepLinks.swift
// Proton Pass - Created on 29/01/2024.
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

import DesignSystem
import Entities
import Macro
import SwiftUI

extension HomepageCoordinator {
    func totpDeepLink(totpUri: String) async {
        do {
            let userId = try await userManager.getActiveUserId()
            guard await isTotpAllowed(userId: userId) else {
                let message = #localized("Your organization doesn't allow adding 2FA secrets")
                bannerManager.displayTopErrorMessage(message)
                return
            }
            let viewModel = TotpLoginsViewModel(totpUri: totpUri)
            let view = TotpLoginsView(viewModel: viewModel)
            let viewController = UIHostingController(rootView: view)
            viewController.setDetentType(.large, parentViewController: rootViewController)

            present(viewController)
        } catch {
            handle(error: error)
        }
    }

    @available(iOS 26.0, *)
    func importCredentials(token: UUID) async {
        do {
            let result = try await parseCxpImport(token: token)
            router.present(for: .cxpImport(result))
        } catch {
            handle(error: error)
        }
    }

    func presentCreateEditLoginView(mode: ItemMode) {
        do {
            let viewModel = try CreateEditLoginViewModel(mode: mode,
                                                         upgradeChecker: upgradeChecker)
            viewModel.delegate = self
            let view = CreateEditLoginView(viewModel: viewModel)
            present(view)
        } catch {
            logger.error(error)
            bannerManager.displayTopErrorMessage(error)
        }
    }
}
