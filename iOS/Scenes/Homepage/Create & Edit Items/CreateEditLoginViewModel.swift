//
// CreateEditLoginViewModel.swift
// Proton Pass - Created on 05/08/2022.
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

import AVFoundation
import Client
import CodeScanner
import Combine
import Core
import DIComposition
import Entities
import FactoryKit
import Macro
import Screens
import SwiftUI

@MainActor
protocol CreateEditLoginViewModelDelegate: AnyObject {
    func createEditLoginViewModelWantsToGenerateAlias(options: AliasOptions,
                                                      creationInfo: AliasCreationLiteInfo,
                                                      delegate: any AliasCreationLiteInfoDelegate)
}

@MainActor
// swiftlint:disable:next type_body_length
final class CreateEditLoginViewModel: BaseCreateEditItemViewModel, DeinitPrintable {
    deinit { print(deinitMessage) }

    @Published private(set) var canAddOrEdit2FAURI = true
    @Published private(set) var passkeys: [Passkey] = []

    @Published var emailOrUsername = ""
    @Published var email = ""
    @Published var username = ""
    @Published private(set) var emailUsernameExpanded = false

    @Published var password = ""
    private(set) var isPasswordLocked = false
    @Published private(set) var passwordScore: PasswordScore?
    private var originalTotpUri = ""
    @Published var totpUri = ""
    @Published private(set) var totpUriErrorMessage = ""
    @Published var autofillUrls: [IdentifiableObject<AutofillUrl>] = [.init(value: .init(url: "",
                                                                                         mode: .default))]
    @Published var invalidURLs = [String]()

    @Published private(set) var loading = false
    @Published private(set) var aliasesAllowed = true

    private var allowedAndroidApps: [AllowedAndroidApp] = []

    @Published private(set) var passkeyRequest: PasskeyCredentialRequest?
    private var passkeyResponse: CreatePasskeyResponse?

    /// Proton account email address
    private(set) var emailAddress: String = ""

    private let aliasRepository = dependency(\RepositoryContainer.aliasRepository)
    private let router = dependency(\RouterContainer.mainUIKitSwiftUIRouter)

    private var aliasOptions: AliasOptions?
    @Published private var aliasCreationLiteInfo: AliasCreationLiteInfo?
    var isAlias: Bool {
        aliasCreationLiteInfo != nil
    }

    private let sanitizeTotpUriForEditing = dependency(\UseCasesContainer.sanitizeTotpUriForEditing)
    private let sanitizeTotpUriForSaving = dependency(\UseCasesContainer.sanitizeTotpUriForSaving)
    private let createPasskey = dependency(\UseCasesContainer.createPasskey)
    private let validateEmail = dependency(\UseCasesContainer.validateEmail)
    private let getSharedPreferences = dependency(\UseCasesContainer.getSharedPreferences)
    @LazyInjected(\UseCasesContainer.getOrganizationSettings) private var getOrganizationSettings
    @LazyInjected(\UseCasesContainer.scorePassword) private var scorePassword
    @LazyInjected(\UseCasesContainer.getParentDomainMatchingExamples) private var getParentDomainMatchingExamples

    weak var delegate: (any CreateEditLoginViewModelDelegate)?

    var domainMatchingSupported: Bool {
        getFeatureFlagStatus(for: FeatureFlagType.passAutofillUrlAdvancedModes)
    }

    override init(mode: ItemMode,
                  upgradeChecker: any UpgradeCheckerProtocol) throws {
        try super.init(mode: mode,
                       upgradeChecker: upgradeChecker)
        emailAddress = userManager.currentActiveUser.value?.addresses.first?.email ?? ""

        setUp()
    }

    override func bindValues() {
        super.bindValues()
        defer {
            if getSharedPreferences().alwaysShowUsernameField {
                expandEmailAndUsername()
            }
        }

        switch mode {
        case let .clone(itemContent), let .edit(itemContent):
            if case let .login(data) = itemContent.contentData {
                emailOrUsername = data.email.isEmpty ? data.username : data.email
                emailUsernameExpanded = !data.email.isEmpty && !data.username.isEmpty
                email = data.email
                username = data.username

                password = data.password
                originalTotpUri = data.totpUri
                totpUri = sanitizeTotpUriForEditing(data.totpUri)
                allowedAndroidApps = data.allowedAndroidApps
                passkeys = data.passkeys
                if let websites = data.resolvedAutofillUrls.nilIfEmpty {
                    // Leave the blank placeholder row in place for an item with no website at all
                    autofillUrls = websites.map { .init(value: $0) }
                }
            }

        case let .create(type):
            if case let .login(title, email, password, url, note, totpUri, _, request, passwordLocked) = type {
                passkeyRequest = request
                isPasswordLocked = passwordLocked
                self.title = title ?? request?.relyingPartyIdentifier ?? ""
                emailOrUsername = email ?? ""
                self.password = password ?? ""
                self.note = note ?? ""
                username = request?.userName ?? ""
                if let totpUri {
                    self.totpUri = sanitizeTotpUriForEditing(totpUri)
                }
                autofillUrls = [url ?? request?.relyingPartyIdentifier ?? ""]
                    .map { .init(value: .init(url: $0, mode: .default)) }
            }

            // Edit mode skips this check so users past the 2FA limit keep access to their data
            Task { [weak self] in
                guard let self else { return }
                do {
                    canAddOrEdit2FAURI = try await upgradeChecker.canHaveMoreLoginsWith2FA()
                } catch {
                    logger.error(error)
                    router.display(element: .displayErrorBanner(error))
                }
            }
        }
    }

    override var itemContentType: ItemContentType {
        .login
    }

    override func saveButtonTitle() -> String {
        guard case let .create(type) = mode,
              case let .login(_, _, _, _, _, _, autofill, _, _) = type,
              autofill else {
            return super.saveButtonTitle()
        }
        return #localized("Create & AutoFill")
    }

    @MainActor
    override func generateItemContent() async -> ItemContentProtobuf? {
        do {
            // A read-only secret can't be corrected, so it is saved as is rather than rejected
            let sanitizedTotpUri = if totpEditability == .readOnly {
                originalTotpUri
            } else {
                try sanitizeTotpUriForSaving(originalUri: originalTotpUri, editedUri: totpUri)
            }

            let sanitizedAutofillUrls = autofillUrls.compactMap { url -> AutofillUrl? in
                guard !url.value.url.isEmpty else { return nil }
                guard url.value.mode.shouldValidateUrl else { return url.value }
                return URLUtils.Sanitizer.sanitize(url.value.url)
                    .map { AutofillUrl(url: $0, mode: url.value.mode) }
            }

            let sanitizedUrls = sanitizedAutofillUrls.map(\.url)

            var passkeys = passkeys
            do {
                // Regenerate on every save attempt so a retry re-checks the passkey policy
                passkeyResponse = nil
                if let newPasskey = try await newPasskey() {
                    passkeys.append(newPasskey.toPasskey)
                }
            } catch {
                handle(error)
                return nil
            }

            var finalEmail = ""
            var finalUsername = ""

            if emailUsernameExpanded {
                finalEmail = email
                finalUsername = username
            } else if validateEmail(email: emailOrUsername) {
                finalEmail = emailOrUsername
            } else {
                finalUsername = emailOrUsername
            }

            let logInData = ItemContentData.login(.init(email: finalEmail,
                                                        username: finalUsername,
                                                        password: password,
                                                        totpUri: sanitizedTotpUri,
                                                        urls: sanitizedUrls,
                                                        autofillUrls: sanitizedAutofillUrls,
                                                        allowedAndroidApps: allowedAndroidApps,
                                                        passkeys: passkeys))
            return ItemContentProtobuf(name: title,
                                       note: note,
                                       itemUuid: UUID().uuidString,
                                       data: logInData,
                                       customFields: customFields)
        } catch {
            totpUriErrorMessage = #localized("Invalid TOTP URI")
            return nil
        }
    }

    override func newPasskey() async throws -> CreatePasskeyResponse? {
        if let passkeyRequest, passkeyResponse == nil {
            passkeyResponse = try await createPasskey(passkeyRequest,
                                                      userId: userManager.getActiveUserId(),
                                                      bundle: .main,
                                                      device: .current)
        }
        return passkeyResponse
    }

    override func generateAliasCreationInfo() -> AliasCreationInfo? {
        guard let aliasCreationLiteInfo else { return nil }

        return .init(prefix: aliasCreationLiteInfo.prefix,
                     suffix: aliasCreationLiteInfo.suffix,
                     mailboxIds: aliasCreationLiteInfo.mailboxes.map(\.ID))
    }

    override func generateAliasItemContent() -> ItemContentProtobuf? {
        guard isAlias else { return nil }
        return .init(name: title,
                     note: #localized("Alias of login item \"%@\"", title),
                     itemUuid: UUID().uuidString,
                     data: .alias,
                     customFields: [])
    }

    override func additionalEdit() async throws -> AdditionalItemEditResult {
        let userId = try await userManager.getActiveUserId()
        guard let aliasCreationInfo = generateAliasCreationInfo(),
              let aliasItemContent = generateAliasItemContent() else { return .default }
        try await itemRepository.createAlias(userId: userId,
                                             info: aliasCreationInfo,
                                             itemContent: aliasItemContent,
                                             shareId: selectedContainer.share.shareId,
                                             folderId: selectedContainer.folder?.folderId)
        return .init(edited: true, slNote: nil)
    }

    override func telemetryEventTypes() -> [TelemetryEventType] {
        if !totpAllowed, !totpUri.isEmpty {
            // Under a disabling policy the save only persists a removal
            []
        } else if originalTotpUri.isEmpty, !totpUri.isEmpty {
            [.twoFaCreation]
        } else if totpUri != sanitizeTotpUriForEditing(originalTotpUri) {
            // totpUri was loaded sanitized, so compare against the sanitized original
            [.twoFaUpdate]
        } else {
            []
        }
    }

    override func checkAndSave() {
        if validateURLs() {
            super.checkAndSave()
        }
    }

    var totpEditability: TotpEditability {
        .init(totpAllowed: totpAllowed, hasValue: !totpUri.isEmpty)
    }

    func applyAliasPolicy() async {
        do {
            if let settings = try await getOrganizationSettings() {
                aliasesAllowed = settings.aliasCreateMode != .nobody
            }
        } catch {
            handle(error)
        }
    }

    func generateAlias() {
        Task { [weak self] in
            guard let self else { return }
            defer { loading = false }
            do {
                loading = true
                if aliasOptions == nil {
                    aliasOptions = try await aliasRepository
                        .getAliasOptions(shareId: selectedContainer.share.shareId)
                }
                if let aliasOptions,
                   let firstSuffix = aliasOptions.suffixes.first,
                   let firstMailbox = aliasOptions.mailboxes.first {
                    var prefix = PrefixUtils.generatePrefix(fromTitle: title)
                    if prefix.isEmpty {
                        prefix = String.random(allowedCharacters: [.lowercase, .digit], length: 5)
                    }

                    let info = AliasCreationLiteInfo(prefix: prefix,
                                                     suffix: firstSuffix,
                                                     mailboxes: [firstMailbox])
                    delegate?.createEditLoginViewModelWantsToGenerateAlias(options: aliasOptions,
                                                                           creationInfo: info,
                                                                           delegate: self)
                }
            } catch {
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func expandEmailAndUsername() {
        guard !emailUsernameExpanded else { return }
        defer { emailUsernameExpanded = true }
        guard emailOrUsername != email, emailOrUsername != username else { return }

        if validateEmail(email: emailOrUsername) {
            email = emailOrUsername
        } else {
            username = emailOrUsername
        }
    }

    func useRealEmailAddress() {
        if emailUsernameExpanded {
            email = emailAddress
        } else {
            emailOrUsername = emailAddress
        }
    }

    func pastePasswordFromClipboard() {
        password = getClipboardContent()
    }

    func removeAlias() {
        aliasCreationLiteInfo = nil
        email = ""
        emailOrUsername = ""
    }

    override func handleScanResult(_ result: Result<String, any Error>,
                                   customField: CustomField? = nil) {
        switch result {
        case let .success(scanResult):
            if let customField {
                editCustomField(customField, update: .content(scanResult))
            } else {
                totpUri = scanResult
            }

        case let .failure(error):
            router.display(element: .displayErrorBanner(error))
        }
    }

    func validateURLs() -> Bool {
        let applicableUrls = autofillUrls.filter(\.value.mode.shouldValidateUrl)
        invalidURLs = applicableUrls.map(\.value.url).compactMap { url in
            if url.isEmpty {
                return nil
            }
            if URLUtils.Sanitizer.sanitize(url) == nil {
                return url
            }
            return nil
        }
        return invalidURLs.isEmpty
    }

    func remove(passkey: Passkey) {
        passkeys.removeAll(where: { $0.keyID == passkey.keyID })
    }

    func handlePasswordResult(_ result: Result<GeneratedPassword, any Error>) {
        switch result {
        case let .success(generated):
            password = generated.value

        case let .failure(error):
            handle(error)
        }
    }

    func handleUsernameResult(_ result: Result<String, any Error>) {
        switch result {
        case let .success(username):
            if emailUsernameExpanded {
                self.username = username
            } else {
                emailOrUsername = username
            }

        case let .failure(error):
            handle(error)
        }
    }

    func update(mode: AutofillUrlMode, for url: IdentifiableObject<AutofillUrl>) {
        let id = url.id
        guard let index = autofillUrls.firstIndex(where: { $0.id == id }) else {
            assertionFailure("AutofillURL not found \(id)")
            return
        }
        autofillUrls[index].value.mode = mode
    }

    func parentDomainMatchingExamples(for url: String) -> [DomainMatchingExample] {
        getParentDomainMatchingExamples(for: url)
    }
}

// MARK: - SetUP & Utils

private extension CreateEditLoginViewModel {
    func setUp() {
        bindValues()

        $selectedContainer
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                guard let self else { return }
                // Reset alias options after switching vault because
                // options are bound to vaults
                if aliasOptions != nil {
                    aliasOptions = nil
                    aliasCreationLiteInfo = nil
                    email = ""
                }
            }
            .store(in: &cancellables)

        $totpUri
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                guard let self else { return }
                totpUriErrorMessage = ""
            }
            .store(in: &cancellables)

        $password
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] passwordValue in
                guard let self else { return }
                // swiftlint:disable:next nil_if_empty
                passwordScore = passwordValue.isEmpty ? nil : scorePassword(passwordValue)
            }
            .store(in: &cancellables)

        UsernameTip.enabled = true
    }
}

// MARK: - AliasCreationLiteInfoDelegate

extension CreateEditLoginViewModel: AliasCreationLiteInfoDelegate {
    func aliasLiteCreationInfo(_ info: AliasCreationLiteInfo) {
        aliasCreationLiteInfo = info
        if emailUsernameExpanded {
            email = info.aliasAddress
        } else {
            emailOrUsername = info.aliasAddress
        }
    }
}
