//
// CredentialProviderViewController.swift
// Proton Pass - Created on 26/09/2022.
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

import AuthenticationServices
import Entities
import FactoryKit
import ProtonCoreCryptoGoImplementation

final class CredentialProviderViewController: ASCredentialProviderViewController {
    private lazy var coordinator: CredentialProviderCoordinator = .init(rootViewController: self,
                                                                        context: extensionContext)
    private let resetFactory = dependency(\AutoFillUseCaseContainer.resetFactory)
    private let cancelAutoFill = dependency(\AutoFillUseCaseContainer.cancelAutoFill)

    override func viewDidLoad() {
        super.viewDidLoad()
        injectDefaultCryptoImplementation()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        NotificationCenter.default.post(name: .recordLastActiveTimestamp, object: nil)
        resetFactory()
    }

    override func prepareCredentialList(for serviceIdentifiers: [ASCredentialServiceIdentifier]) {
        coordinator.setUpAndStart(mode: .showAllLogins(serviceIdentifiers, nil))
    }

    /// Passkey-agnostic, must always implement this function
    override func prepareInterfaceForExtensionConfiguration() {
        coordinator.setUpAndStart(mode: .configuration)
    }

    override func prepareOneTimeCodeCredentialList(for serviceIdentifiers: [ASCredentialServiceIdentifier]) {
        coordinator.setUpAndStart(mode: .showOneTimeCodes(serviceIdentifiers))
    }

    override func prepareInterfaceForUserChoosingTextToInsert() {
        coordinator.setUpAndStart(mode: .arbitraryTextInsertion)
    }

    override func prepareCredentialList(for serviceIdentifiers: [ASCredentialServiceIdentifier],
                                        requestParameters: ASPasskeyCredentialRequestParameters) {
        coordinator.setUpAndStart(mode: .showAllLogins(serviceIdentifiers, requestParameters))
    }

    override func provideCredentialWithoutUserInteraction(for credentialRequest: any ASCredentialRequest) {
        guard let autoFillRequest = credentialRequest.autoFillRequest else { return }
        coordinator.setUpAndStart(mode: .checkAndAutoFill(autoFillRequest))
    }

    override func prepareInterfaceToProvideCredential(for credentialRequest: any ASCredentialRequest) {
        guard let autoFillRequest = credentialRequest.autoFillRequest else { return }
        coordinator.setUpAndStart(mode: .authenticateAndAutofill(autoFillRequest))
    }

    override func prepareInterface(forPasskeyRegistration registrationRequest: any ASCredentialRequest) {
        guard let passkeyCredentialRequest = registrationRequest.passkeyCredentialRequest else {
            return
        }
        coordinator.setUpAndStart(mode: .passkeyRegistration(passkeyCredentialRequest))
    }
}

// MARK: - Password Generation (iOS 26.2+)

@available(iOS 26.2, *)
extension CredentialProviderViewController {
    override func performWithoutUserInteraction(generatePasswordsRequest request: ASGeneratePasswordsRequest) {
        coordinator.setUpAndStart(mode: .generatePasswords(request.passwordRules, withUI: false))
    }

    override func prepareInterface(for request: ASGeneratePasswordsRequest) {
        coordinator.setUpAndStart(mode: .generatePasswords(request.passwordRules, withUI: true))
    }
}

// MARK: - Password Saving (iOS 26.2+)

@available(iOS 26.2, *)
extension CredentialProviderViewController {
    override func performWithoutUserInteractionIfPossible(savePasswordRequest: ASSavePasswordRequest) {
        let request = SavePasswordRequest(savePasswordRequest)
        cancelAutoFill(reason: request.canPromptUser ? .userInteractionRequired : .failed,
                       context: extensionContext)
    }

    override func prepareInterface(for request: ASSavePasswordRequest) {
        coordinator.setUpAndStart(mode: .savePassword(SavePasswordRequest(request)))
    }
}
