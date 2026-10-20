//
// AutoFillViewModel.swift
// Proton Pass - Created on 11/09/2024.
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

@preconcurrency import AuthenticationServices
import Combine
import Core
import DIComposition
import Entities
import FactoryKit
import Foundation
import Macro
import Screens
import SwiftUI

@MainActor
protocol AutoFillViewModelDelegate: AnyObject {
    func autoFillViewModelWantsToCreateNewItem(_ info: ItemCreationInfo)
    func autoFillViewModelWantsToSelectUser(_ users: [UserUiModel])
    func autoFillViewModelWantsToCancel()
    func autoFillViewModelWantsToLogOut()
}

@MainActor
class AutoFillViewModel<T: AutoFillCredentialsFetchResult>: ObservableObject {
    @Published var results: [T] = []
    @Published private(set) var showFolderSyncBanner = false

    @Published var selectedUser: UserUiModel? {
        didSet {
            selectedUserUpdated.send(())
        }
    }

    /// Triggered in `didSet` block to workaround @Published's behavior
    /// of sinking when the value is not yet updated
    let selectedUserUpdated = PassthroughSubject<Void, Never>()

    var cancellables = Set<AnyCancellable>()

    private let shareIdToUserManager: any ShareIdToUserManagerProtocol
    private let userForNewItemSubject: UserForNewItemSubject

    let users: [UserUiModel]

    @LazyInjected(\ServiceContainer.userEventsSynchronizer) private var userEventsSynchronizer
    @LazyInjected(\RepositoryContainer.organizationRepository) private var organizationRepository
    @LazyInjected(\ToolingContainer.logger) var logger
    @LazyInjected(\RouterContainer.mainUIKitSwiftUIRouter) var router
    @LazyInjected(\UseCasesContainer.canEditItem) var canEditItem
    @LazyInjected(\UseCasesContainer.shouldShowFolderSyncBanner) private var shouldShowFolderSyncBanner
    @LazyInjected(\AutoFillUseCaseContainer.associateUrlAndAutoFill) var associateUrlAndAutoFill

    weak var delegate: (any AutoFillViewModelDelegate)?
    private(set) weak var context: ASCredentialProviderExtensionContext?

    private var needFullSync = false
    let sortTypeUpdated = PassthroughSubject<Void, Never>()

    @AppStorage(Constants.sortTypeKey, store: kSharedUserDefaults)
    var selectedSortType = SortType.mostRecent {
        didSet {
            sortTypeUpdated.send(())
        }
    }

    var showMainVaultsOnlyBanner: Bool {
        guard let selectedUser, selectedUser.plan.isFreeUser,
              let result = results.first(where: { $0.userId == selectedUser.id }) else {
            return false
        }
        return result.vaults.representingVaults.count > 2
    }

    var searchBarPlaceholder: String {
        if let selectedUser {
            switch selectedUser.plan.planType {
            case .free:
                #localized("Search in oldest 2 vaults")

            default:
                #localized("Search in all vaults")
            }
        } else {
            #localized("Search in %lld accounts", users.count)
        }
    }

    var shouldAskForUserWhenCreatingNewItem: Bool {
        users.count > 1 && selectedUser == nil
    }

    /// Vautls of all users keeping only the first one of the ones sharing the same `VaultID`
    private var uniqueVaults: [Share] {
        results.flatMap(\.vaults).deduplicated
    }

    init(context: ASCredentialProviderExtensionContext?,
         users: [UserUiModel],
         userForNewItemSubject: UserForNewItemSubject) {
        self.context = context
        self.users = users
        self.userForNewItemSubject = userForNewItemSubject
        shareIdToUserManager = ShareIdToUserManager(users: users)
        setUp()
        changeToLoadingState()
    }

    /// Set up after initialization, `super` must be called when overidding
    func setUp() {
        if users.count == 1 {
            selectedUser = users.first
        }

        userForNewItemSubject
            .sink { [weak self] user in
                guard let self else { return }
                createNewItem(userId: user.id)
            }
            .store(in: &cancellables)

        let userIds = Set(users.map(\.id))
        organizationRepository.passkeyPolicyChanges
            .filter { userIds.contains($0) }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                Task { [weak self] in
                    guard let self else { return }
                    await fetchItems()
                }
            }
            .store(in: &cancellables)
    }

    // swiftlint:disable unavailable_function
    func getVaults(userId: String) -> [Share]? {
        fatalError("Must be overridden by subclasses")
    }

    func generateItemCreationInfo(userId: String) -> ItemCreationInfo {
        fatalError("Must be overridden by subclasses")
    }

    func isErrorState() -> Bool {
        fatalError("Must be overridden by subclasses")
    }

    @concurrent
    // swiftlint:disable:next unneeded_throws_rethrows
    func fetchAutoFillCredentials(userId: String) async throws -> T {
        fatalError("Must be overridden by subclasses")
    }

    // swiftlint:enable unavailable_function

    func changeToErrorState(_ error: any Error) {}
    func changeToLoadingState() {}

    @concurrent
    func fetchItems() async {
        do {
            if await isErrorState() {
                await changeToLoadingState()
            }

            var results = [T]()
            for user in users {
                let result = try await fetchAutoFillCredentials(userId: user.id)
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    shareIdToUserManager.index(vaults: result.vaults,
                                               userId: result.userId)
                }
                results.append(result)
            }

            await MainActor.run { [weak self] in
                guard let self else { return }
                self.results = results
            }
        } catch {
            await logger.error(error)
            await changeToErrorState(error)
        }
    }

    @concurrent
    func refreshFolderSyncBanner() async {
        guard await !needFullSync else {
            return
        }
        let show = await shouldShowFolderSyncBanner()
        await setShowFolderSyncBanner(show)
    }

    private func setShowFolderSyncBanner(_ show: Bool) {
        guard show != showFolderSyncBanner else {
            return
        }
        showFolderSyncBanner = show
    }
}

// MARK: - Non trivial common operations

extension AutoFillViewModel {
    func sync(ignoreError: Bool) async {
        do {
            var shouldRefreshItems = false
            for user in users {
                let syncResult = try await userEventsSynchronizer.sync(userId: user.id, readOnly: true)
                if syncResult.contains(.fullRefreshNeeded) {
                    needFullSync = true
                    setShowFolderSyncBanner(true)
                }
                shouldRefreshItems = shouldRefreshItems || syncResult.contains(.dataUpdated)
            }

            if shouldRefreshItems {
                await fetchItems()
            }
        } catch {
            logger.error(error)
            if !ignoreError {
                changeToErrorState(error)
            }
        }
    }

    func createNewItem(userId: String?) {
        guard let userId = userId ?? selectedUser?.id else {
            assertionFailure("No userID selected to create new item")
            return
        }
        do {
            guard getVaults(userId: userId) != nil else {
                throw PassError.vault(.vaultsNotFound(userId: userId))
            }
            let info = generateItemCreationInfo(userId: userId)
            delegate?.autoFillViewModelWantsToCreateNewItem(info)
        } catch {
            handle(error)
        }
    }

    /// Show the sheet at the coordinator level instead of a view modifier
    /// because SwiftUI's confirmationDialog (action sheet) as well as alerts
    /// don't inherit colorScheme from its parent view
    func presentSelectUserActionSheet() {
        delegate?.autoFillViewModelWantsToSelectUser(users)
    }

    func getUserForUiDisplay(for item: any ItemIdentifiable) -> UserUiModel? {
        guard users.count > 1, selectedUser == nil else { return nil }
        do {
            return try shareIdToUserManager.getUser(for: item)
        } catch {
            handle(error)
            return nil
        }
    }

    func getUser(for item: any ItemIdentifiable) throws -> UserUiModel {
        try shareIdToUserManager.getUser(for: item)
    }

    nonisolated func getAllObjects<Object: ItemIdentifiable & Hashable>(_ keyPath: KeyPath<T, [Object]>)
        async -> [Object] {
        let uniqueShareIds = await Set(uniqueVaults.map(\.shareId))
        return await results
            .flatMap { $0[keyPath: keyPath] }
            .filter { uniqueShareIds.contains($0.shareId) }
    }
}

// MARK: - Trivial common operations

extension AutoFillViewModel {
    func handleAuthenticationSuccess() {
        logger.info("Local authentication succesful")
    }

    func handleAuthenticationFailure() {
        logger.error("Failed to locally authenticate. Logging out.")
        delegate?.autoFillViewModelWantsToLogOut()
    }

    func handleCancel() {
        delegate?.autoFillViewModelWantsToCancel()
    }

    func upgrade() {
        router.present(for: .upgradeFlow)
    }

    func handle(_ error: any Error,
                file: String = #file,
                function: String = #function,
                line: UInt = #line,
                column: UInt = #column) {
        if error is CancellationError {
            return
        }
        logger.error(error, file: file, function: function, line: line, column: column)
        router.display(element: .displayErrorBanner(error))
    }
}
