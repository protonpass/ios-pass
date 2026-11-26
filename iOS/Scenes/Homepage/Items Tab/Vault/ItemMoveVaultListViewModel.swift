//
// ItemMoveVaultListViewModel.swift
// Proton Pass - Created on 29/03/2023.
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
import Combine
import Core
import DIComposition
import Entities
import FactoryKit
import Foundation
import Macro
import Screens
import Stores

@MainActor
final class ItemMoveVaultListViewModel: ObservableObject, DeinitPrintable {
    deinit { print(deinitMessage) }

    private let upgradeChecker = dependency(\ServiceContainer.upgradeChecker)
    private let logger = dependency(\ToolingContainer.logger)
    private let router = dependency(\RouterContainer.mainUIKitSwiftUIRouter)
    private let moveItemsBetweenContainers = dependency(\UseCasesContainer.moveItemsBetweenContainers)
    private let currentSelectedItems = dependency(\DataContainer.currentSelectedItems)
    @LazyInjected(\ServiceContainer.appContentManager) private var appContentManager
    @LazyInjected(\RepositoryContainer.itemRepository) private var itemRepository
    @LazyInjected(\RepositoryContainer.accessRepository) private var accessRepository
    @LazyInjected(\UseCasesContainer.getFeatureFlagStatus) private var getFeatureFlagStatus

    @Published private(set) var isFreeUser = false
    @Published private(set) var showWarning = false
    @Published private(set) var folderSupported = false
    @Published var selectedContainer: ShareSelectionPayload?
    @Published var expandedContainerIds = Set<String>()

    let allSharesContent: [ShareContent]
    private let context: MovingContext
    private var cancellables = Set<AnyCancellable>()

    init(allVaults: [ShareContent], context: MovingContext) {
        allSharesContent = allVaults.sortedByHidden()
        self.context = context
        let fromShareId: String? = switch context {
        case let .singleItem(item):
            item.shareId

        case let .allItems(vault):
            vault.shareId

        case let .allItemsInFolder(folder):
            folder.shareId

        case .selectedItems:
            nil
        }

        if let fromShareId,
           let shareContent = appContentManager
               .getShareContent(for: fromShareId) {
            selectedContainer = ShareSelectionPayload(share: shareContent.share, folder: nil)
        }

        accessRepository.access
            .receive(on: DispatchQueue.main)
            .sink { [weak self] access in
                guard let self else { return }
                folderSupported =
                    FolderSupportState(flagEnabled: getFeatureFlagStatus(for: FeatureFlagType
                                           .passFolder),
                    plan: access?.access.plan)
                    .canCreateAndModifyFolders
            }
            .store(in: &cancellables)

        Task { [weak self] in
            guard let self else { return }
            do {
                isFreeUser = try await upgradeChecker.isFreeUser()

                if case let .singleItem(item) = context {
                    if let item = try await itemRepository.getItem(shareId: item.shareId,
                                                                   itemId: item.itemId) {
                        showWarning = item.item.revision > 50
                    }
                }
            } catch {
                logger.error(error)
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func upgrade() {
        router.present(for: .upselling(featureUpsell: true))
    }

    func doMove() {
        guard let selectedContainer,
              selectedContainer.share.isVaultRepresentation else {
            assertionFailure("Should have a selected container")
            return
        }
        Task { [weak self] in
            guard let self else { return }
            defer { router.display(element: .globalLoading(shouldShow: false)) }
            do {
                router.display(element: .globalLoading(shouldShow: true))
                try await moveItemsBetweenContainers(context: context,
                                                     to: selectedContainer.share.shareId,
                                                     destinationFolderId: selectedContainer.folder?.folderId)
                let destination: MoveDestination = if let folder = selectedContainer.folder {
                    .folder(name: folder.content.name)
                } else {
                    .vault(name: selectedContainer.share.vaultName ?? "")
                }
                router.display(element: successMessage(destination: destination))
                currentSelectedItems.send([])
            } catch {
                logger.error(error)
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func toggleDisplayContainerContent(containerId: String) {
        if expandedContainerIds.remove(containerId) == nil {
            expandedContainerIds.insert(containerId)
        }
    }
}

private extension ItemMoveVaultListViewModel {
    enum MoveDestination {
        case vault(name: String)
        case folder(name: String)
    }

    func successMessage(destination: MoveDestination) -> UIElementDisplay {
        switch context {
        case let .singleItem(item):
            .successMessage(singleItemMessage(destination: destination),
                            config: .dismissAndRefresh(with: .update(item.type)))

        case let .allItems(fromVault):
            .successMessage(allItemsMessage(fromVaultName: fromVault.vaultName ?? "",
                                            destination: destination),
                            config: .dismissAndRefresh)

        case let .allItemsInFolder(folder):
            .successMessage(allItemsInFolderMessage(fromFolderName: folder.content.name,
                                                    destination: destination),
                            config: .dismissAndRefresh)

        case let .selectedItems(items):
            .successMessage(selectedItemsMessage(count: items.count, destination: destination),
                            config: .dismissAndRefresh)
        }
    }

    func singleItemMessage(destination: MoveDestination) -> String {
        switch destination {
        case let .vault(name): #localized("Item moved to vault « %@ »", name)
        case let .folder(name): #localized("Item moved to folder « %@ »", name)
        }
    }

    func allItemsMessage(fromVaultName: String, destination: MoveDestination) -> String {
        switch destination {
        case let .vault(name):
            #localized("Items from « %@ » moved to vault « %@ »", fromVaultName, name)

        case let .folder(name):
            #localized("Items from « %@ » moved to folder « %@ »", fromVaultName, name)
        }
    }

    func allItemsInFolderMessage(fromFolderName: String, destination: MoveDestination) -> String {
        switch destination {
        case let .vault(name):
            #localized("Items from folder « %@ » moved to vault « %@ »", fromFolderName, name)

        case let .folder(name):
            #localized("Items from folder « %@ » moved to folder « %@ »", fromFolderName, name)
        }
    }

    func selectedItemsMessage(count: Int, destination: MoveDestination) -> String {
        switch destination {
        case let .vault(name): #localized("%lld items moved to vault « %@ »", count, name)
        case let .folder(name): #localized("%lld items moved to folder « %@ »", count, name)
        }
    }
}
