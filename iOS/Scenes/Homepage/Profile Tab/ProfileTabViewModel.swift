//
// ProfileTabViewModel.swift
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
import DIComposition
import Entities
import FactoryKit
import LocalAuthentication
import Macro
import ProtonCoreDataModel
import ProtonCoreFeatureFlags
import ProtonCoreLogin
import ProtonCoreServices
import Screens
import SwiftUI
import UseCases

struct StorageUiModel {
    let used: Int
    let total: Int
}

@MainActor
final class ProfileTabViewModel: ObservableObject, DeinitPrintable {
    deinit { print(deinitMessage) }

    private let credentialManager = dependency(\ServiceContainer.credentialManager)
    private let isTotpAllowed = dependency(\UseCasesContainer.isTotpAllowed)
    private let logger = dependency(\ToolingContainer.logger)
    private let preferencesManager = dependency(\ToolingContainer.preferencesManager)
    private let accessRepository = dependency(\RepositoryContainer.accessRepository)
    private let notificationService = dependency(\ServiceContainer.notificationService)
    private let securitySettingsCoordinator: SecuritySettingsCoordinator

    private let policy = dependency(\ToolingContainer.localAuthenticationEnablingPolicy)
    private let getAuthMethods = dependency(\UseCasesContainer.getLocalAuthenticationMethods)
    private let checkBiometryType = dependency(\UseCasesContainer.checkBiometryType)
    private let router = dependency(\RouterContainer.mainUIKitSwiftUIRouter)
    private let itemTypeSelection = dependency(\DataContainer.itemTypeSelection)

    // Use cases
    private let indexAllLoginItems = dependency(\UseCasesContainer.indexAllLoginItems)
    private let unindexAllLoginItems = dependency(\UseCasesContainer.unindexAllLoginItems)
    private let enableAutoFill = dependency(\UseCasesContainer.enableAutoFill)
    private let makePassDashboardUrl = dependency(\UseCasesContainer.makePassDashboardUrl)
    private let getSharedPreferences = dependency(\UseCasesContainer.getSharedPreferences)
    private let updateSharedPreferences = dependency(\UseCasesContainer.updateSharedPreferences)
    private let secureLinkManager = dependency(\ServiceContainer.secureLinkManager)
    private let getFeatureFlagStatus = dependency(\UseCasesContainer.getFeatureFlagStatus)

    /// Repositories
    private let userSettingsRepository = dependency(\RepositoryContainer.userSettingsRepository)

    @LazyInjected(\ServiceContainer.userManager) private var userManager
    @LazyInjected(\UseCasesContainer.switchUser) private var switchUser
    @LazyInjected(\UseCasesContainer.getOrganizationSettings)
    private var getOrganizationSettings
    @LazyInjected(\RepositoryContainer.organizationRepository)
    private var organizationRepository

    @Published private(set) var localAuthenticationMethod: LocalAuthenticationMethodUiModel = .none
    @Published private var supportedLocalAuthenticationMethods = [LocalAuthenticationMethodUiModel]()
    var canUpdateAppLockTime: Bool {
        supportedLocalAuthenticationMethods.contains(where: { $0 == .none })
    }

    @Published private(set) var appLockTime: AppLockTime
    @Published private(set) var fallbackToPasscode: Bool
    /// Whether user has picked Proton Pass as AutoFill provider in Settings
    @Published private(set) var autoFillEnabled = false
    @Published private(set) var quickTypeBar: Bool
    @Published private(set) var automaticallyCopyTotpCode: Bool
    @Published private(set) var showAutomaticCopyTotpCodeExplanation = false
    @Published private(set) var totpAllowed = true
    @Published private(set) var plan: Entities.Plan?
    @Published private(set) var secureLinks: [SecureLink]?
    @Published private(set) var aliasesAllowed = true

    // Accounts management
    @Published private var currentActiveUser: UserData?
    @Published private(set) var isEasyDeviceMigrationEnabled = false

    var activeAccountDetail: AccountCellDetail? {
        if let currentActiveUser {
            .init(id: currentActiveUser.userId,
                  isPremium: isPremiumUser(currentActiveUser.userId),
                  initial: currentActiveUser.initial,
                  displayName: currentActiveUser.displayName,
                  planName: planName(currentActiveUser.userId),
                  email: currentActiveUser.email)
        } else {
            nil
        }
    }

    /// User data of all logged in accounts
    @Published private var userAccounts = [UserData]()
    var accountDetails: [AccountCellDetail] {
        userAccounts.map { .init(id: $0.userId,
                                 isPremium: isPremiumUser($0.userId),
                                 initial: $0.initial,
                                 displayName: $0.displayName,
                                 planName: planName($0.userId),
                                 email: $0.email) }
    }

    /// Accesses of all logged in accounts
    @Published private var accesses = [UserAccess]()

    private var currentUserTask: Task<Void, Never>?
    private var accessesTask: Task<Void, Never>?
    private var exportFlowTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    var isChromeInstalled: Bool {
        #if DEBUG
        return true
        #else
        if let url = URL(string: "googlechrome://"), UIApplication.shared.canOpenURL(url) {
            return true
        }
        return false
        #endif
    }

    var storageUiModel: StorageUiModel? {
        guard let plan, plan.storageAllowed else { return nil }
        return .init(used: plan.storageUsed, total: plan.storageQuota)
    }

    init(childCoordinatorDelegate: any ChildCoordinatorDelegate) {
        let access = accessRepository.access.value?.access
        plan = access?.plan
        let securitySettingsCoordinator = SecuritySettingsCoordinator()
        securitySettingsCoordinator.delegate = childCoordinatorDelegate
        self.securitySettingsCoordinator = securitySettingsCoordinator

        let preferences = getSharedPreferences()
        appLockTime = preferences.appLockTime
        fallbackToPasscode = preferences.fallbackToPasscode
        quickTypeBar = preferences.quickTypeBar
        automaticallyCopyTotpCode = preferences.automaticallyCopyTotpCode && preferences
            .localAuthenticationMethod != .none
        accesses = accessRepository.accesses.value
        setUp()
    }

    func reload() async {
        autoFillEnabled = await credentialManager.isAutoFillEnabled
        refreshLocalAuthenticationMethod()
        await loadTotpPolicy()
        await refreshPlan()
        async let authMethod: Void = updateSupportedLocalAuthenticationMethods()
        async let secureLink: Void = fetchSecureLinks()
        _ = await (authMethod, secureLink)
    }
}

// MARK: - Public APIs

extension ProfileTabViewModel {
    func upgrade() {
        router.present(for: .upselling(featureUpsell: false))
    }

    func webUpgrade() {
        router.navigate(to: .urlPage(urlString: makePassDashboardUrl(comparing: nil)))
    }

    func loadTotpPolicy() async {
        guard let userId = userManager.activeUserId else { return }
        totpAllowed = await isTotpAllowed(userId: userId)
    }

    func refreshPlan() async {
        do {
            let access = try await accessRepository.refreshAccess(userId: nil).access
            plan = access.plan
            if let settings = try await getOrganizationSettings() {
                aliasesAllowed = settings.aliasCreateMode != .nobody
            }
        } catch {
            // Cancelled when the active user changes, e.g. while switching accounts
            guard !(error is CancellationError) else { return }
            logger.error(error)
        }
    }

    func updateSupportedLocalAuthenticationMethods() async {
        do {
            supportedLocalAuthenticationMethods = try await getAuthMethods(policy: policy)
        } catch {
            logger.error(error)
        }
    }

    func editLocalAuthenticationMethod() {
        guard !supportedLocalAuthenticationMethods.isEmpty else {
            assertionFailure("No local authentication methods supported")
            return
        }
        securitySettingsCoordinator.editMethod(supportedLocalAuthenticationMethods)
    }

    func editAppLockTime() {
        guard canUpdateAppLockTime else { return }
        securitySettingsCoordinator.editAppLockTime()
    }

    func editPINCode() {
        securitySettingsCoordinator.editPINCode()
    }

    func handleEnableAutoFillAction() {
        Task { [weak self] in
            guard let self else { return }
            let outcome = await enableAutoFill()
            if outcome.needsInstructions {
                router.present(for: .autoFillInstructions)
            }
            if outcome.handled {
                autoFillEnabled = await credentialManager.isAutoFillEnabled
            }
        }
    }

    func handleItemTypeSelection(_ type: ItemContentType) {
        itemTypeSelection.send(type)
    }

    func showLoginsWith2fa() {
        router.present(for: .loginsWith2fa)
    }

    func toggleFallbackToPasscode() {
        Task { [weak self] in
            guard let self else { return }
            do {
                let newValue = !fallbackToPasscode
                try await updateSharedPreferences(\.fallbackToPasscode, value: newValue)
                fallbackToPasscode = newValue
            } catch {
                handle(error: error)
            }
        }
    }

    func toggleQuickTypeBar() {
        Task { [weak self] in
            guard let self else { return }
            defer { router.display(element: .globalLoading(shouldShow: false)) }
            do {
                router.display(element: .globalLoading(shouldShow: true))
                let newValue = !quickTypeBar
                async let updateSharedPreferences: () = updateSharedPreferences(\.quickTypeBar,
                                                                                value: newValue)
                async let reindex: () = reindexCredentials(newValue)
                _ = try await (updateSharedPreferences, reindex)
                quickTypeBar = newValue
            } catch {
                handle(error: error)
            }
        }
    }

    func toggleAutomaticCopyTotpCode() {
        Task { [weak self] in
            guard let self else { return }
            do {
                let localAuthenticationMethod = getSharedPreferences().localAuthenticationMethod
                if !automaticallyCopyTotpCode, localAuthenticationMethod == .none {
                    showAutomaticCopyTotpCodeExplanation = true
                    return
                }
                let newValue = !automaticallyCopyTotpCode
                if newValue {
                    notificationService.requestNotificationPermission()
                }
                try await updateSharedPreferences(\.automaticallyCopyTotpCode, value: newValue)
                automaticallyCopyTotpCode = newValue && localAuthenticationMethod != .none
            } catch {
                handle(error: error)
            }
        }
    }

    func manageAccount(_ account: AccountCellDetail) {
        router.action(.manage(userId: account.id))
    }

    func showSignInToAnotherDevice() {
        router.present(for: .signInToAnotherDevice)
    }

    func showSettingsMenu() {
        router.present(for: .settings)
    }

    func showAliasSyncConfiguration() {
        router.present(for: .aliasesSyncConfiguration)
    }

    func showPasswordHistory() {
        router.present(for: .passwordHistory)
    }

    func showPrivacyPolicy() {
        router.navigate(to: .urlPage(urlString: ProtonLink.privacyPolicy))
    }

    func showTermsOfService() {
        router.navigate(to: .urlPage(urlString: ProtonLink.termsOfService))
    }

    func showImportInstructions() {
        router.navigate(to: .urlPage(urlString: ProtonLink.howToImport))
    }

    func beginExportFlow() {
        guard exportFlowTask == nil else { return }
        exportFlowTask = Task { [weak self] in
            guard let self else { return }
            defer { exportFlowTask = nil }
            do {
                let access = try await accessRepository.getAccess(userId: nil)
                if let organization = try await organizationRepository.getOrganization(userId: access.userId),
                   !organization.exportAllowed {
                    let message = #localized("Your organization doesn't allow exporting data")
                    router.display(element: .errorMessage(message))
                    return
                }
                router.present(for: .cxpExport)
            } catch {
                handle(error: error)
            }
        }
    }

    func showTutorial() {
        router.present(for: .tutorial)
    }

    func open(urlString: String) {
        router.navigate(to: .urlPage(urlString: urlString))
    }

    func showReportSuccessMessage() {
        router.display(element: .successMessage(#localized("Report successfully sent")))
    }

    func `switch`(to account: AccountCellDetail) {
        guard account.id != currentActiveUser?.userId else { return }
        Task { [weak self] in
            guard let self else {
                return
            }
            do {
                try await switchUser(userId: account.id)

                if UIDevice.current.isIpad, !UIApplication.shared.hasRegularWidth {
                    router.action(.manage(userId: account.id))
                }
            } catch {
                handle(error: error)
            }
        }
    }

    func addAccount() {
        router.present(for: .addAccount)
    }

    func signOut(account: AccountCellDetail) {
        router.action(.signOut(userId: account.id))
    }
}

// MARK: - Secure link

extension ProfileTabViewModel {
    func fetchSecureLinks() async {
        do {
            secureLinks = try await secureLinkManager.updateSecureLinks()
        } catch {
            logger.error(error)
        }
    }

    func showSecureLinkList() {
        router.present(for: .secureLinks(asSheet: false))
    }

    func upsell() {
        router.present(for: .upselling(featureUpsell: true))
    }
}

// MARK: - Private APIs

private extension ProfileTabViewModel {
    func setUp() {
        setupTask()
        publisherSetup()
    }

    func setupTask() {
        Task {
            do {
                let userId = try await userManager.getActiveUserId()
                let userSettings = await userSettingsRepository.getSettings(for: userId)
                let qrLoginOptedOut = userSettings.flags.edmOptOut == .optedOut
                let qrLoginFeatureDisabled = getFeatureFlagStatus(for: CoreFeatureFlagType
                    .easyDeviceMigrationDisabled)

                let isDeviceSecured: Bool = {
                    #if targetEnvironment(simulator)
                    return true
                    #else
                    let context = LAContext()
                    var error: NSError?

                    return context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
                    #endif
                }()

                isEasyDeviceMigrationEnabled = !qrLoginFeatureDisabled && !qrLoginOptedOut && isDeviceSecured
            } catch {
                isEasyDeviceMigrationEnabled = false
                handle(error: error)
            }
        }
    }

    func publisherSetup() {
        preferencesManager
            .sharedPreferencesUpdates
            .receive(on: DispatchQueue.main)
            .sink { [weak self] preference in
                guard let self else { return }

                if preference.keyPath == \SharedPreferences.localAuthenticationMethod {
                    refreshLocalAuthenticationMethod()
                    showAutomaticCopyTotpCodeExplanation = false
                }
                if preference.keyPath == \SharedPreferences.appLockTime,
                   let value = preference.value as? AppLockTime {
                    appLockTime = value
                }
            }
            .store(in: &cancellables)

        secureLinkManager.currentSecureLinks
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] newLinks in
                guard let self, secureLinks != newLinks else { return }
                secureLinks = newLinks
            }
            .store(in: &cancellables)

        userManager
            .allUserAccounts
            .receive(on: DispatchQueue.main)
            .sink { [weak self] accounts in
                guard let self else { return }
                userAccounts = accounts
            }
            .store(in: &cancellables)

        userManager
            .currentActiveUser
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                guard let self else { return }
                activeUserDidChange(user)
            }
            .store(in: &cancellables)

        accessRepository.accesses
            .receive(on: DispatchQueue.main)
            .sink { [weak self] accesses in
                guard let self else { return }
                self.accesses = accesses
                accessesTask?.cancel()
                accessesTask = nil
                accessesTask = Task { [weak self] in
                    guard let self else {
                        return
                    }
                    await updateSupportedLocalAuthenticationMethods()
                }
            }
            .store(in: &cancellables)

        accessRepository.access
            .receive(on: DispatchQueue.main)
            .compactMap(\.self)
            .removeDuplicates()
            .sink { [weak self] userAccess in
                guard let self,
                      let currentActiveUser,
                      currentActiveUser.userId == userAccess.userId else { return }
                plan = userAccess.access.plan
            }
            .store(in: &cancellables)
    }

    func activeUserDidChange(_ user: UserData?) {
        currentActiveUser = user
        currentUserTask?.cancel()
        currentUserTask = nil
        guard user != nil else { return }
        currentUserTask = Task { [weak self] in
            guard let self else {
                return
            }
            await loadTotpPolicy()
            await refreshPlan()
            await fetchSecureLinks()
        }
    }

    func refreshLocalAuthenticationMethod() {
        switch getSharedPreferences().localAuthenticationMethod {
        case .none:
            localAuthenticationMethod = .none
            automaticallyCopyTotpCode = false

        case .biometric:
            do {
                let biometryType = try checkBiometryType(policy: policy)
                localAuthenticationMethod = .biometric(biometryType)
            } catch {
                // Fallback to `none`, not much we can do except displaying the error
                logger.error(error)
                router.display(element: .displayErrorBanner(error))
                localAuthenticationMethod = .none
            }

        case .pin:
            localAuthenticationMethod = .pin
        }
    }

    func reindexCredentials(_ indexable: Bool) async throws {
        // When not enabled, iOS already deleted the credential database.
        // Attempting to populate this database will throw an error anyway so early exit here
        guard autoFillEnabled else { return }
        logger.trace("Reindexing credentials")
        if indexable {
            try await indexAllLoginItems()
        } else {
            try await unindexAllLoginItems()
        }
        logger.info("Reindexed credentials")
    }

    func isPremiumUser(_ userId: String) -> Bool {
        accesses.first(where: { $0.userId == userId })?.access.plan.isFreeUser == false
    }

    func planName(_ userId: String) -> String? {
        accesses.first(where: { $0.userId == userId })?.access.plan.displayName
    }

    func handle(error: any Error,
                file: String = #file,
                function: String = #function,
                line: UInt = #line,
                column: UInt = #column) {
        logger.error(error, file: file, function: function, line: line, column: column)
        router.display(element: .displayErrorBanner(error))
    }
}

private extension UserData {
    var userId: String {
        user.ID
    }

    var displayName: String {
        if user.displayName?.isEmpty == true {
            user.name ?? ""
        } else {
            user.displayName ?? user.name ?? ""
        }
    }

    var email: String {
        user.email ?? ""
    }

    var initial: String {
        user.name?.first?.uppercased() ?? user.email?.first?.uppercased() ?? ""
    }
}
