//
// LogInDetailViewModel.swift
// Proton Pass - Created on 07/09/2022.
// Copyright (c) 2022 Proton Technologies AG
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
import Macro
import SwiftUI

@MainActor
final class LogInDetailViewModel: BaseItemDetailViewModel, DeinitPrintable {
    deinit { print(deinitMessage) }

    @Published private(set) var passkeys = [Passkey]()
    @Published private(set) var name = ""
    @Published private(set) var email = ""
    @Published private(set) var username = ""
    @Published private(set) var autofillUrls: [AutofillUrl] = []
    @Published private(set) var password = ""
    @Published private(set) var isPasswordHidden = false
    @Published private(set) var totpUri = ""
    @Published private(set) var note = ""
    @Published private(set) var passwordScore: PasswordScore?
    @Published private(set) var totpTokenState = TOTPTokenState.loading
    @Published private var aliasItem: SymmetricallyEncryptedItem?
    @Published private(set) var securityIssues: [ItemWeaknessDisplay]?
    @Published private(set) var reusedItems: FetchableObject<[ItemContent]> = .fetching
    @Published private(set) var passkeysAllowed = true

    var isAlias: Bool {
        aliasItem != nil
    }

    var domainMatchingSupported: Bool {
        getFeatureFlagStatus(for: FeatureFlagType.passAutofillUrlAdvancedModes)
    }

    let showExcludedWeaknesses: Bool
    private var monitorStatus: SecurityAffectedItem?

    override var offersIncludeInMonitoring: Bool {
        if showExcludedWeaknesses {
            return !isMonitored || !itemContent.item.suppressedChecks.isEmpty
        }
        guard isPerCheckExclusionEnabled, let monitorStatus else {
            return super.offersIncludeInMonitoring
        }
        return monitorStatus.hasNothingMonitored
    }

    override var flagsToToggleFullMonitoring: [ItemFlag] {
        if offersIncludeInMonitoring, showExcludedWeaknesses || isPerCheckExclusionEnabled {
            return itemContent.item.flagsToRestoreMonitoring
        }
        guard isPerCheckExclusionEnabled else {
            return super.flagsToToggleFullMonitoring
        }
        return itemContent.item.flagsToExcludeFromMonitoring
    }

    private let scorePassword = dependency(\UseCasesContainer.scorePassword)
    private let getLoginSecurityIssues = dependency(\UseCasesContainer.getLoginSecurityIssues)
    private let passMonitorRepository = dependency(\RepositoryContainer.passMonitorRepository)
    private let arePasskeysAllowed = dependency(\UseCasesContainer.arePasskeysAllowed)
    private let isPasswordHiddenForShare = dependency(\UseCasesContainer.isPasswordHidden)

    let totpManager = dependency(\ServiceContainer.totpManager)

    private var fetchSimilarPasswordItemsTask: Task<Void, Never>?
    private var passwordVisibilityTask: Task<Void, Never>?

    init(isShownAsSheet: Bool,
         itemContent: ItemContent,
         upgradeChecker: any UpgradeCheckerProtocol,
         fromPassMonitor: Bool,
         showExcludedWeaknesses: Bool) {
        self.showExcludedWeaknesses = showExcludedWeaknesses
        super.init(isShownAsSheet: isShownAsSheet,
                   itemContent: itemContent,
                   upgradeChecker: upgradeChecker)
        guard fromPassMonitor || isPerCheckExclusionEnabled else {
            return
        }
        getLoginSecurityIssues(itemId: itemContent.id)
            .subscribe(on: DispatchQueue.global())
            .receive(on: DispatchQueue.main)
            .sink { [weak self] affected in
                guard let self else {
                    return
                }
                monitorStatus = affected
                guard let affected else {
                    securityIssues = nil
                    return
                }
                if showExcludedWeaknesses {
                    var rows = affected.suppressedWeaknesses.sorted().map {
                        ItemWeaknessDisplay.weakness($0, isExcluded: true)
                    }
                    if affected.isFullyExcluded {
                        rows.append(.fullyExcluded)
                    }
                    securityIssues = rows
                } else {
                    securityIssues = affected.activeWeaknesses.sorted().map {
                        ItemWeaknessDisplay.weakness($0, isExcluded: false)
                    }
                }
            }
            .store(in: &cancellables)

        $securityIssues.receive(on: DispatchQueue.main)
            .sink { [weak self] issues in
                guard let self, let issues else {
                    return
                }
                if issues.contains(where: \.isReusedPasswordWeakness) {
                    fetchSimilarPasswordItems()
                }
            }.store(in: &cancellables)
    }

    override func bindValues() {
        super.bindValues()
        if case let .login(data) = itemContent.contentData {
            passkeys = data.passkeys
            name = itemContent.name
            note = itemContent.note
            email = data.email
            username = data.username
            password = data.password
            checkPasswordVisibility()
            autofillUrls = data.resolvedAutofillUrls
            totpUri = data.totpUri
            totpManager.bind(uri: data.totpUri)
            getAliasItem(email: data.email, shareId: itemContent.shareId)

            if !data.totpUri.isEmpty {
                checkTotpState()
            } else {
                totpTokenState = .allowed
            }
        } else {
            fatalError("Expecting login type")
        }
    }
}

// MARK: - Private APIs

private extension LogInDetailViewModel {
    /// A share missing from the loaded state is treated as hidden until local storage says otherwise
    func checkPasswordVisibility() {
        passwordVisibilityTask?.cancel()
        if let share = vault?.vault {
            applyPasswordVisibility(hidden: share.passwordHidden)
            return
        }
        applyPasswordVisibility(hidden: true)
        let shareId = itemContent.shareId
        passwordVisibilityTask = Task { [weak self] in
            guard let self else { return }
            let hidden = await isPasswordHiddenForShare(shareId: shareId)
            guard !Task.isCancelled else { return }
            applyPasswordVisibility(hidden: hidden)
        }
    }

    func applyPasswordVisibility(hidden: Bool) {
        isPasswordHidden = hidden && !password.isEmpty
        passwordScore = password.isEmpty || isPasswordHidden ? nil : scorePassword(password)
    }

    func getAliasItem(email: String, shareId: String) {
        Task { [weak self] in
            guard let self else { return }
            do {
                aliasItem = try await itemRepository.getAliasItem(email: email, shareId: shareId)
            } catch {
                handle(error)
            }
        }
    }

    func checkTotpState() {
        Task { [weak self] in
            guard let self else { return }
            do {
                if try await upgradeChecker.canShowTOTPToken(creationDate: itemContent.item.createTime) {
                    totpTokenState = .allowed
                } else {
                    totpTokenState = .notAllowed
                }
            } catch {
                handle(error)
            }
        }
    }
}

// MARK: - Public actions

extension LogInDetailViewModel {
    func loadPasskeyPolicy() async {
        passkeysAllowed = await arePasskeysAllowed(userId: itemContent.userId)
    }

    func viewPasskey(_ passkey: Passkey) {
        router.present(for: .passkeyDetail(passkey))
    }

    func copyEmail() {
        copyToClipboard(text: email, message: #localized("Email copied"))
    }

    func copyItemUsername() {
        copyToClipboard(text: username, message: #localized("Username copied"))
    }

    func copyPassword() {
        guard !password.isEmpty, !isPasswordHidden else { return }
        copyToClipboard(text: password, message: #localized("Password copied"))
    }

    func copyTotpToken(_ token: String) {
        copyToClipboard(text: token, message: #localized("TOTP copied"))
    }

    func showLargePassword() {
        guard !isPasswordHidden else { return }
        showLarge(.password(password))
    }

    func showAliasDetail() {
        guard let aliasItem else { return }
        Task { [weak self] in
            guard let self else { return }
            do {
                if let content = try await itemRepository.getItemContent(shareId: aliasItem.shareId,
                                                                         itemId: aliasItem.itemId) {
                    router.present(for: .itemDetail(content,
                                                    automaticDisplay: true))
                }
            } catch {
                handle(error)
            }
        }
    }

    func showDetail(for item: ItemContent) {
        router.present(for: .itemDetail(item, automaticDisplay: false))
    }

    func showItemList() {
        router.present(for: .passwordReusedItemList(itemContent))
    }

    func openUrl(_ urlString: String) {
        router.navigate(to: .urlPage(urlString: urlString))
    }

    func fetchSimilarPasswordItems() {
        fetchSimilarPasswordItemsTask?.cancel()
        fetchSimilarPasswordItemsTask = Task { [weak self] in
            guard let self else {
                return
            }
            do {
                if !reusedItems.isFetched {
                    reusedItems = .fetching
                }
                let items = try await passMonitorRepository.getItemsWithSamePassword(item: itemContent)
                reusedItems = .fetched(items)
            } catch {
                reusedItems = .error(error)
                handle(error)
            }
        }
    }
}
