//
// ItemsTabViewModel.swift
// Proton Pass - Created on 07/03/2023.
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
@preconcurrency import CryptoKit
import DIComposition
import Entities
import FactoryKit
import Macro
import Screens
import Stores
import SwiftUI

@MainActor
protocol ItemsTabViewModelDelegate: AnyObject {
    func itemsTabViewModelWantsToCreateNewItem(type: ItemContentType)
    func itemsTabViewModelWantsToPresentVaultList()
    func itemsTabViewModelWantsViewDetail(of itemContent: ItemContent)
}

@MainActor
final class ItemsTabViewModel: ObservableObject, PullToRefreshable, DeinitPrintable {
    deinit { print(deinitMessage) }

    @AppStorage(Constants.sortTypeKey, store: kSharedUserDefaults)
    var selectedSortType = SortType.mostRecent

    @AppStorage(Constants.filterTypeKey, store: kSharedUserDefaults)
    private(set) var filterOption = ItemTypeFilterOption.all

    @Published private(set) var pinnedItems: [ItemUiModel]?
    @Published private(set) var showingUpgradeAppBanner = false
    @Published private(set) var banners: [InfoBanner] = []
    @Published private(set) var shouldShowSyncProgress = false
    @Published private(set) var inlineSyncProgress: FullSyncProgressViewModel?
    @Published private(set) var canCreateItem = true
    @Published var isEditMode = false
    @Published var itemToBePermanentlyDeleted: (any ItemTypeIdentifiable)?
    @Published private(set) var sectionedItems: FetchableObject<[SectionedItemUiModel]> = .fetching
    @Published private(set) var vaultCreationAllowed = true
    @Published private(set) var showPromoBadge = false
    @Published var searchMode: SearchMode?
    @Published var showSharedItemsAlert = false
    @Published private(set) var aliasesAllowed = true
    @Published private(set) var totpAllowed = true

    let currentSelectedItems = dependency(\DataContainer.currentSelectedItems)
    @LazyInjected(\ServiceContainer.appContentManager) var appContentManager
    @LazyInjected(\ServiceContainer.fullSyncManager) private var fullSyncManager

    private let itemRepository = dependency(\RepositoryContainer.itemRepository)
    private let logger = dependency(\ToolingContainer.logger)
    private let getPendingUserInvitations = dependency(\UseCasesContainer.getPendingUserInvitations)
    private let doTrashSelectedItems = dependency(\UseCasesContainer.trashSelectedItems)
    private let doRestoreSelectedItems = dependency(\UseCasesContainer.restoreSelectedItems)
    private let doPermanentlyDeleteSelectedItems = dependency(\UseCasesContainer.permanentlyDeleteSelectedItems)
    private let getAllPinnedItems = dependency(\UseCasesContainer.getAllPinnedItems)
    private let symmetricKeyProvider = dependency(\DataContainer.symmetricKeyProvider)
    private let canEditItem = dependency(\UseCasesContainer.canEditItem)
    private let shouldDisplayUpgradeAppBanner = dependency(\UseCasesContainer.shouldDisplayUpgradeAppBanner)
    private let pinItems = dependency(\UseCasesContainer.pinItems)
    private let unpinItems = dependency(\UseCasesContainer.unpinItems)
    @LazyInjected(\ServiceContainer.inAppNotificationManager) var inAppNotificationManager

    @LazyInjected(\UseCasesContainer.getOrganizationSettings)
    private var getOrganizationSettings

    let itemContextMenuHandler = dependency(\UIComponentsContainer.itemContextMenuHandler)
    @LazyInjected(\ServiceContainer.userManager) private var userManager

    @LazyInjected(\UseCasesContainer.checkVaultCreationAllowance)
    private var checkVaultCreationAllowance

    private let isTotpAllowed = dependency(\UseCasesContainer.isTotpAllowed)

    private let router = dependency(\RouterContainer.mainUIKitSwiftUIRouter)
    private let itemTypeSelection = dependency(\DataContainer.itemTypeSelection)

    weak var delegate: (any ItemsTabViewModelDelegate)?
    private var sortTask: Task<Void, Never>?
    private var refreshTask: Task<Void, Never>?
    private var pendingInvites = [Invite]()

    var noVaults: Bool {
        appContentManager.getVaultsCount() == 0
    }

    var isEmpty: Bool {
        appContentManager.state.loadedContent?.isEmpty == true
    }

    private var cancellables = Set<AnyCancellable>()

    /// `PullToRefreshable` conformance
    var pullToRefreshContinuation: CheckedContinuation<Void, Never>?
    let syncEventLoop = dependency(\ServiceContainer.syncEventLoop)

    init() {
        setUp()
    }

    func applyAliasLimitation() async {
        do {
            if let settings = try await getOrganizationSettings() {
                aliasesAllowed = settings.aliasCreateMode != .nobody
            }
        } catch {
            handle(error: error)
        }
    }

    func loadPinnedItems() async {
        guard let symmetricKey = try? await symmetricKeyProvider.getSymmetricKey(),
              let newPinnedItems = try? await getAllPinnedItems()
                  .compactMap({ try? $0.toItemUiModel(symmetricKey) })
        else { return }
        pinnedItems = Array(newPinnedItems.prefix(5))
    }

    func openAppOnAppStore() {
        router.navigate(to: .urlPage(urlString: Constants.appStoreUrl))
    }

    func refresh() {
        guard refreshTask == nil else {
            return
        }
        refreshTask = Task { [weak self] in
            defer {
                // swiftlint:disable:next discouraged_optional_self
                self?.refreshTask = nil
            }
            guard let self else {
                return
            }
            do {
                let userId = try await userManager.getActiveUserId()
                await appContentManager.refresh(userId: userId)
            } catch {
                handle(error: error)
            }
        }
    }

    // swiftlint:disable:next cyclomatic_complexity
    func handleTopbarAction(_ action: ItemsTabTopBarAction) {
        switch action {
        case .onSearch:
            searchMode = .all(appContentManager.shareSelection)

        case .onShowVaultList:
            presentVaultList()

        case .onPin:
            pinSelectedItems()

        case .onUnpin:
            unpinSelectedItems()

        case .onMove:
            if hasSharedItems() {
                showSharedItemsAlert.toggle()
            } else {
                presentVaultListToMoveSelectedItems()
            }

        case .onTrash:
            trashSelectedItems()

        case .onRestore:
            restoreSelectedItems()

        case .onPermanentlyDelete:
            askForBulkPermanentDeleteConfirmation()

        case .onDisableAliases:
            disableSelectedAliases()

        case .onEnableAliases:
            enableSelectedAliases()

        case .onPromoBadgeTapped:
            showNotification()
        }
    }

    func searchPinnedItems() {
        if #available(iOS 26.0, *) {
            router.present(for: .searchPinnedItems)
        } else {
            searchMode = .pinned
        }
    }

    func createNewItem() {
        router.present(for: .createNewItem)
    }
}

// MARK: - Private APIs

private extension ItemsTabViewModel {
    func observeInlineSyncs() {
        fullSyncManager.$fullSyncOperation
            .receive(on: DispatchQueue.main)
            .compactMap(\.self)
            .sink { [weak self] operation in
                guard let self else { return }
                trackInlineSync(operation)
            }
            .store(in: &cancellables)

        // A failed inline sync keeps its retry screen, which must not stay over another account
        userManager.currentActiveUser
            .receive(on: DispatchQueue.main)
            .sink { [weak self] userData in
                guard let self, let userId = inlineSyncProgress?.operation.userId,
                      userId != userData?.user.ID else { return }
                removeInlineSync()
            }
            .store(in: &cancellables)
    }

    func trackInlineSync(_ operation: FullSyncOperation) {
        guard operation.outcome == nil, operation.userId == userManager.activeUserId else { return }

        // The progress sheet takes over, so the retry screen of a failed inline sync must not stay behind
        guard operation.presentation == .inline else {
            removeInlineSync()
            return
        }

        if let inlineSyncProgress {
            inlineSyncProgress.track(operation)
            return
        }

        let viewModel = FullSyncProgressViewModel(operation: operation) { [weak self] operation, outcome in
            guard let self, inlineSyncProgress?.operation === operation else { return }
            removeInlineSync()
            switch outcome {
            case .completed(hasUndecryptableShares: false):
                router.display(element: .infosMessage(#localized("The app is now ready to use"),
                                                      showWhenNoSheets: true))

            case .completed(hasUndecryptableShares: true), .failed:
                router.present(for: .undecryptableSharesBanner(dismissTopSheetBeforeShowing: false))

            case .cancelled:
                break
            }
        }
        inlineSyncProgress = viewModel

        // Syncs that finish within 5 seconds never show the progress, unless they fail
        Task { [weak self] in
            try? await Task.sleep(seconds: 5)
            guard let self, inlineSyncProgress === viewModel else { return }
            shouldShowSyncProgress = true
        }
        Task { [weak self] in
            guard await operation.result().retryableError != nil,
                  let self, inlineSyncProgress === viewModel else { return }
            shouldShowSyncProgress = true
        }
    }

    func removeInlineSync() {
        inlineSyncProgress = nil
        shouldShowSyncProgress = false
    }

    // swiftlint:disable:next cyclomatic_complexity
    func setUp() {
        appContentManager.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                guard let self else { return }
                switch state {
                case .loading:
                    sectionedItems = .fetching

                case .loaded:
                    filterAndSortItems()

                case let .error(error):
                    sectionedItems = .error(error)
                }
            }
            .store(in: &cancellables)

        appContentManager.$shareSelection
            .receive(on: DispatchQueue.main)
            .dropFirst()
            .sink { [weak self] _ in
                guard let self else { return }
                filterAndSortItems()
            }
            .store(in: &cancellables)

        observeInlineSyncs()

        Task { [weak self] in
            guard let self else { return }
            do {
                showingUpgradeAppBanner = try await shouldDisplayUpgradeAppBanner()
            } catch {
                handle(error: error)
            }
        }

        currentSelectedItems
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                objectWillChange.send()
            }
            .store(in: &cancellables)

        getPendingUserInvitations()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] invites in
                guard let self else { return }
                pendingInvites = invites
                refreshBanners(invites)
            }
            .store(in: &cancellables)

        NotificationCenter.default
            .publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                guard let self else { return }
                refreshBanners(pendingInvites)
            }
            .store(in: &cancellables)

        getAllPinnedItems()
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .compactMap(\.self)
            .sink { [weak self] pinnedItems in
                guard let self else { return }
                Task { [weak self] in
                    guard let self else { return }
                    do {
                        let symmetricKey = try await symmetricKeyProvider.getSymmetricKey()
                        let firstPinnedItems = Array(pinnedItems.prefix(5))
                        self.pinnedItems = firstPinnedItems.compactMap { try? $0.toItemUiModel(symmetricKey) }
                    } catch {
                        handle(error: error)
                    }
                }
            }
            .store(in: &cancellables)

        itemTypeSelection
            .receive(on: DispatchQueue.main)
            .sink { [weak self] type in
                guard let self else { return }
                appContentManager.select(.all, filterOption: .precise(type))
                router.display(element: .infosMessage(type.filterMessage))
            }
            .store(in: &cancellables)

        inAppNotificationManager.notificationToDisplay
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                guard let self else { return }
                showPromoBadge = notification?.displayType == .promo
            }
            .store(in: &cancellables)
    }

    func refreshBanners(_ invites: [Invite]? = nil) {
        var banners = [InfoBanner]()
        if let invites, !invites.isEmpty {
            if let newUserInvite = invites.first(where: \.fromNewUser) {
                router.present(for: .acceptRejectInvite(newUserInvite))
            } else {
                banners.append(invites.toInfoBanners)
            }
        }
        self.banners = banners
    }

    func selectOrDeselect(_ item: ItemUiModel) {
        var items = currentSelectedItems.value
        if items.contains(item) {
            items.removeAll { $0 == item }
        } else {
            items.append(item)
        }
        currentSelectedItems.send(items)
        if items.isEmpty {
            isEditMode = false
        }
    }

    /// `function` & `line` default to the call site so the log points at the failing operation
    /// instead of this helper.
    func handle(error: any Error,
                file: String = #file,
                function: String = #function,
                line: UInt = #line,
                column: UInt = #column) {
        logger.error(error, file: file, function: function, line: line, column: column)
        router.display(element: .displayErrorBanner(error))
    }
}

// MARK: - Public APIs

extension ItemsTabViewModel {
    func createVault() {
        router.present(for: .vaultCreateEdit(vault: nil))
    }

    func setCanCreateItem(_ canCreate: Bool) {
        canCreateItem = canCreate
    }

    func filterAndSortItems() {
        sortTask?.cancel()
        sortTask = Task { [weak self] in
            guard let self else { return }
            await filterAndSortItemsAsync(sortType: selectedSortType)

            // Nil while signing out the last account, whose content reset re-filters the list
            guard let userId = userManager.activeUserId else { return }
            totpAllowed = await isTotpAllowed(userId: userId)
            do {
                let allowance = try await checkVaultCreationAllowance(userId: userId, newVaultCount: 1)
                guard !Task.isCancelled else { return }
                vaultCreationAllowed = allowance != .notAllowedByOrganization
            } catch {
                guard !Task.isCancelled else { return }
                handle(error: error)
            }
        }
    }

    @Sendable
    func forceSyncIfNotEditMode() async {
        if !isEditMode {
            await forceSync()
        }
    }

    func isSelected(_ item: any ItemIdentifiable) -> Bool {
        currentSelectedItems.value.contains(item)
    }

    func isEditable(_ item: any ItemIdentifiable) -> Bool {
        canEditItem(vaults: appContentManager.getAllShares(), item: item)
    }

    func isPasswordHidden(_ item: any ItemIdentifiable) -> Bool {
        appContentManager.getAllShares().hidesPassword(of: item) == true
    }

    // False negative on unhandled_throwing_task rule. Double check later with newer version of SwiftLint
    // swiftlint:disable unhandled_throwing_task
    func pinSelectedItems() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                try await pinItems(items.filter { $0.pinned == false })
            } successMessage: { items in
                #localized("%lld items successfully pinned", items.count)
            }
        }
    }

    func unpinSelectedItems() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                try await unpinItems(items.filter(\.pinned))
            } successMessage: { items in
                #localized("%lld items successfully unpinned", items.count)
            }
        }
    }

    func hasSharedItems() -> Bool {
        currentSelectedItems.value.contains(where: \.shared)
    }

    func presentVaultListToMoveSelectedItems() {
        let items = currentSelectedItems.value
        router.present(for: .moveItemsBetweenVaults(.selectedItems(items)))
    }

    func trashSelectedItems() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                try await doTrashSelectedItems(items)
            } successMessage: { items in
                #localized("%lld items moved to trash", items.count)
            }
        }
    }

    func restoreSelectedItems() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                try await doRestoreSelectedItems(items)
            } successMessage: { items in
                #localized("Restored %lld items", items.count)
            }
        }
    }

    func permanentlyDeleteSelectedItems() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                let userId = try await userManager.getActiveUserId()
                try await doPermanentlyDeleteSelectedItems(userId: userId, items)
            } successMessage: { items in
                #localized("Permanently deleted %lld items", items.count)
            }
        }
    }

    func disableSelectedAliases() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                let userId = try await userManager.getActiveUserId()
                try await itemRepository.changeAliasStatus(userId: userId,
                                                           items: items.filter(\.aliasEnabled),
                                                           enabled: false)
            } successMessage: { items in
                #localized("%lld aliases disabled", items.count)
            }
        }
    }

    func enableSelectedAliases() {
        Task { [weak self] in
            guard let self else { return }
            await performBulkAction { [weak self] items in
                guard let self else { return }
                let userId = try await userManager.getActiveUserId()
                try await itemRepository.changeAliasStatus(userId: userId,
                                                           items: items.filter(\.aliasDisabled),
                                                           enabled: true)
            } successMessage: { items in
                #localized("%lld aliases enabled", items.count)
            }
        }
    }

    func showNotification() {
        inAppNotificationManager.updateCurrentPromoState(.unread)
    }

    // swiftlint:enable unhandled_throwing_task

    func askForBulkPermanentDeleteConfirmation() {
        let items = currentSelectedItems.value
        guard !items.isEmpty else {
            assertionFailure("No selected items to permanently delete")
            return
        }
        let aliasCount = items.count { $0.isAlias }
        router.alert(.bulkPermanentDeleteConfirmation(itemCount: items.count,
                                                      aliasCount: aliasCount))
    }

    func createNewItem(type: ItemContentType) {
        delegate?.itemsTabViewModelWantsToCreateNewItem(type: type)
    }

    func handleAction(banner: InfoBanner) {
        switch banner {
        case let .invite(invites: invites):
            if let firstInvite = invites.first {
                router.present(for: .acceptRejectInvite(firstInvite))
            }
        }
    }

    func presentVaultList() {
        switch appContentManager.state {
        case .loaded:
            delegate?.itemsTabViewModelWantsToPresentVaultList()

        default:
            logger.error("Can not present vault list. Vaults are not loaded.")
        }
    }

    func viewDetail(of item: any ItemIdentifiable) {
        Task { [weak self] in
            guard let self else { return }
            do {
                if let itemContent = try await itemRepository.getItemContent(shareId: item.shareId,
                                                                             itemId: item.itemId) {
                    delegate?.itemsTabViewModelWantsViewDetail(of: itemContent)
                }
            } catch {
                handle(error: error)
            }
        }
    }

    func handleSelection(_ item: ItemUiModel) {
        if isEditMode {
            selectOrDeselect(item)
        } else {
            viewDetail(of: item)
        }
    }

    func handleThumbnailSelection(_ item: ItemUiModel) {
        let shares = appContentManager.getAllShares()
        let isMultiEditable = shares.first { $0.id == item.shareId }?.canMutiSelectEdit ?? false

        if isMultiEditable {
            selectOrDeselect(item)
            isEditMode = true
        }
    }

    func disableAlias() {
        guard let itemToBePermanentlyDeleted else { return }
        itemContextMenuHandler.disableAlias(itemToBePermanentlyDeleted)
    }

    func permanentlyDelete() {
        guard let itemToBePermanentlyDeleted else { return }
        itemContextMenuHandler.deletePermanently(itemToBePermanentlyDeleted)
    }
}

private extension ItemsTabViewModel {
    func performBulkAction(_ action: ([ItemUiModel]) async throws -> Void,
                           successMessage: ([ItemUiModel]) -> String,
                           file: String = #file,
                           function: String = #function,
                           line: UInt = #line,
                           column: UInt = #column) async {
        defer { router.display(element: .globalLoading(shouldShow: false)) }
        do {
            router.display(element: .globalLoading(shouldShow: true))
            let items = currentSelectedItems.value
            try await action(items)
            currentSelectedItems.send([])
            let message = successMessage(items)
            router.display(element: .successMessage(message, config: .dismissAndRefresh))
        } catch {
            handle(error: error, file: file, function: function, line: line, column: column)
        }
    }

    @concurrent
    func filterAndSortItemsAsync(sortType: SortType) async {
        do {
            let filteredItems = await appContentManager.getFilteredItems()

            let sectionedItems: [SectionedItemUiModel]
            switch await selectedSortType {
            case .mostRecent:
                let sortedResult = try filteredItems.mostRecentSortResult()
                sectionedItems = sortedResult.buckets.compactMap { bucket in
                    guard !bucket.items.isEmpty else { return nil }
                    return .init(id: bucket.id,
                                 sectionTitle: bucket.type.title,
                                 items: bucket.items)
                }

            case .alphabeticalAsc, .alphabeticalDesc:
                let sortedResult = try filteredItems.alphabeticalSortResult(direction: sortType.sortDirection)
                sectionedItems = sortedResult.buckets.compactMap { bucket in
                    guard !bucket.items.isEmpty else { return nil }
                    return .init(id: bucket.letter.character,
                                 sectionTitle: bucket.letter.character,
                                 items: bucket.items)
                }

            case .newestToOldest, .oldestToNewest:
                let sortedResult = try filteredItems.monthYearSortResult(direction: sortType.sortDirection)
                sectionedItems = sortedResult.buckets.compactMap { bucket in
                    guard !bucket.items.isEmpty else { return nil }
                    return .init(id: bucket.monthYear.relativeString,
                                 sectionTitle: bucket.monthYear.relativeString,
                                 items: bucket.items)
                }
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.sectionedItems = .fetched(sectionedItems)
            }
        } catch {
            if error is CancellationError {
                #if DEBUG
                print("Cancelled \(#function)")
                #endif
                return
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                sectionedItems = .error(error)
            }
        }
    }
}

// MARK: - SyncEventLoopPullToRefreshDelegate

extension ItemsTabViewModel: SyncEventLoopPullToRefreshDelegate {
    nonisolated func pullToRefreshShouldStopRefreshing() {
        Task { [weak self] in
            guard let self else {
                return
            }
            await stopRefreshing()
        }
    }
}

private extension [Invite] {
    var toInfoBanners: InfoBanner {
        .invite(self)
    }
}
