//
// AutoFillUseCase+DependencyInjections.swift
// Proton Pass - Created on 31/07/2023.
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

import AuthenticationServices
import Client
import Core
import DIComposition
import FactoryKit
import Foundation
import UseCases

final class AutoFillUseCaseContainer: SharedContainer, AutoRegistering {
    static let shared = AutoFillUseCaseContainer()
    let manager = ContainerManager()

    func autoRegister() {
        manager.defaultScope = .shared
    }
}

private extension AutoFillUseCaseContainer {
    var logManager: any LogManagerProtocol {
        ToolingContainer.shared.logManager()
    }

    var symmetricKeyProvider: any SymmetricKeyProvider {
        DataContainer.shared.symmetricKeyProvider()
    }

    var itemRepository: any ItemRepositoryProtocol {
        RepositoryContainer.shared.itemRepository()
    }

    var shareRepository: any ShareRepositoryProtocol {
        RepositoryContainer.shared.shareRepository()
    }

    var accessRepository: any AccessRepositoryProtocol {
        RepositoryContainer.shared.accessRepository()
    }

    var createPasskey: any CreatePasskeyUseCase {
        UseCasesContainer.shared.createPasskey()
    }

    var resolvePasskeyChallenge: any ResolvePasskeyChallengeUseCase {
        UseCasesContainer.shared.resolvePasskeyChallenge()
    }

    var arePasskeysAllowed: any ArePasskeysAllowedUseCase {
        UseCasesContainer.shared.arePasskeysAllowed()
    }

    var isTotpAllowed: any IsTotpAllowedUseCase {
        UseCasesContainer.shared.isTotpAllowed()
    }

    var matchUrls: any MatchUrlsUseCase {
        UseCasesContainer.shared.matchUrls()
    }

    var userManager: any UserManagerProtocol {
        ServiceContainer.shared.userManager()
    }

    var totpService: any TOTPServiceProtocol {
        ServiceContainer.shared.totpService()
    }

    var localTextAutoFillHistoryEntryDatasource: any LocalTextAutoFillHistoryEntryDatasourceProtocol {
        RepositoryContainer.shared.localTextAutoFillHistoryEntryDatasource()
    }
}

extension AutoFillUseCaseContainer {
    var mapServiceIdentifierToURL: Factory<any MapASCredentialServiceIdentifierToURLUseCase> {
        self { MapASCredentialServiceIdentifierToURL() }
    }

    @MainActor
    var copyTotpTokenAndNotify: Factory<any CopyTotpTokenAndNotifyUseCase> {
        self { CopyTotpTokenAndNotify(logManager: self.logManager,
                                      generateTotpToken: UseCasesContainer.shared.generateTotpToken(),
                                      getSharedPreferences: UseCasesContainer.shared.getSharedPreferences(),
                                      copyToClipboard: UseCasesContainer.shared.copyToClipboard(),
                                      notificationService: ServiceContainer.shared.notificationService(),
                                      upgradeChecker: ServiceContainer.shared.upgradeChecker()) }
    }

    var fetchCredentials: Factory<any FetchCredentialsUseCase> {
        self { FetchCredentials(symmetricKeyProvider: self.symmetricKeyProvider,
                                accessRepository: self.accessRepository,
                                itemRepository: self.itemRepository,
                                shareRepository: self.shareRepository,
                                matchUrls: self.matchUrls,
                                mapServiceIdentifierToURL: self.mapServiceIdentifierToURL(),
                                arePasskeysAllowed: self.arePasskeysAllowed,
                                isTotpAllowed: self.isTotpAllowed,
                                logManager: self.logManager) }
    }

    var fetchItemsForTextInsertion: Factory<any FetchItemsForTextInsertionUseCase> {
        self {
            FetchItemsForTextInsertion(symmetricKeyProvider: self.symmetricKeyProvider,
                                       accessRepository: self.accessRepository,
                                       itemRepository: self.itemRepository,
                                       shareRepository: self.shareRepository,
                                       textAutoFillHistoryEntryDatasource: self
                                           .localTextAutoFillHistoryEntryDatasource,
                                       isTotpAllowed: self.isTotpAllowed,
                                       logManager: self.logManager)
        }
    }

    var getItemsForPasskeyCreation: Factory<any GetItemsForPasskeyCreationUseCase> {
        self { GetItemsForPasskeyCreation(symmetricKeyProvider: self.symmetricKeyProvider,
                                          shareRepository: self.shareRepository,
                                          itemRepository: self.itemRepository,
                                          accessRepository: self.accessRepository,
                                          isTotpAllowed: self.isTotpAllowed) }
    }

    var createAndAssociatePasskey: Factory<any CreateAndAssociatePasskeyUseCase> {
        self { CreateAndAssociatePasskey(logManager: self.logManager,
                                         itemRepository: self.itemRepository,
                                         createPasskey: self.createPasskey,
                                         updateLastUseTimeAndReindex: self.updateLastUseTimeAndReindex(),
                                         reindexLoginItem: self.reindexLoginItem(),
                                         completePasskeyRegistration: self.completePasskeyRegistration()) }
    }

    var generateAuthorizationCredential: Factory<any GenerateAuthorizationCredentialUseCase> {
        self { GenerateAuthorizationCredential(itemRepository: self.itemRepository,
                                               resolvePasskeyChallenge: self.resolvePasskeyChallenge,
                                               totpService: self.totpService) }
    }

    var completePasskeyRegistration: Factory<any CompletePasskeyRegistrationUseCase> {
        self { CompletePasskeyRegistration(addTelemetryEvent: UseCasesContainer.shared.addTelemetryEvent(),
                                           resetFactory: self.resetFactory()) }
    }

    @MainActor
    var checkAndAutoFill: Factory<any CheckAndAutoFillUseCase> {
        self { CheckAndAutoFill(credentialProvider: DataContainer.shared.credentialProvider(),
                                canSkipLocalAuthentication: self.canSkipLocalAuthentication(),
                                generateAuthorizationCredential: self.generateAuthorizationCredential(),
                                cancelAutoFill: self.cancelAutoFill(),
                                completeAutoFill: self.completeAutoFill()) }
    }

    @MainActor
    var autoFillCredentials: Factory<any AutoFillCredentialsUseCase> {
        self { AutoFillCredentials(itemRepository: self.itemRepository,
                                   totpService: self.totpService,
                                   completeAutoFill: self.completeAutoFill()) }
    }

    @MainActor
    var autoFillPasskey: Factory<any AutoFillPasskeyUseCase> {
        self { AutoFillPasskey(resolveChallenge: self.resolvePasskeyChallenge,
                               completeAutoFill: self.completeAutoFill()) }
    }

    @MainActor
    var associateUrlAndAutoFill: Factory<any AssociateUrlAndAutoFillUseCase> {
        self { AssociateUrlAndAutoFill(itemRepository: self.itemRepository,
                                       totpService: self.totpService,
                                       completeAutoFill: self.completeAutoFill()) }
    }

    var cancelAutoFill: Factory<any CancelAutoFillUseCase> {
        self { CancelAutoFill(saveAllLogs: UseCasesContainer.shared.saveAllLogs(),
                              resetFactory: self.resetFactory()) }
    }

    @MainActor
    var completeAutoFill: Factory<any CompleteAutoFillUseCase> {
        self { CompleteAutoFill(logManager: self.logManager,
                                telemetryRepository: RepositoryContainer.shared.telemetryEventRepository(),
                                userManager: self.userManager,
                                copyTotpTokenAndNotify: self.copyTotpTokenAndNotify(),
                                updateLastUseTimeAndReindex: self.updateLastUseTimeAndReindex(),
                                arePasskeysAllowed: self.arePasskeysAllowed,
                                isTotpAllowed: self.isTotpAllowed,
                                reindexLoginItem: self.reindexLoginItem(),
                                cancelAutoFill: self.cancelAutoFill(),
                                resetFactory: self.resetFactory()) }
    }

    var completeTextAutoFill: Factory<any CompleteTextAutoFillUseCase> {
        self { CompleteTextAutoFill(userManager: self.userManager,
                                    datasource: RepositoryContainer.shared
                                        .localTextAutoFillHistoryEntryDatasource()) }
    }

    var completeConfiguration: Factory<any CompleteConfigurationUseCase> {
        self { CompleteConfiguration(resetFactory: self.resetFactory()) }
    }

    var resetFactory: Factory<any ResetFactoryUseCase> {
        self { ResetFactory() }
    }

    var reindexLoginItem: Factory<any ReindexLoginItemUseCase> {
        self { ReindexLoginItem(manager: ServiceContainer.shared.credentialManager(),
                                matchUrls: self.matchUrls,
                                mapServiceIdentifierToUrl: self.mapServiceIdentifierToURL(),
                                arePasskeysAllowed: self.arePasskeysAllowed,
                                isTotpAllowed: self.isTotpAllowed) }
    }

    var updateLastUseTimeAndReindex: Factory<any UpdateLastUseTimeAndReindexUseCase> {
        self { UpdateLastUseTimeAndReindex(itemRepository: self.itemRepository,
                                           localShareDatasource: RepositoryContainer.shared
                                               .localShareDatasource(),
                                           reindexLoginItem: self.reindexLoginItem()) }
    }

    var canSkipLocalAuthentication: Factory<any CanSkipLocalAuthenticationUseCase> {
        self {
            CanSkipLocalAuthentication(currentDateProvider: ToolingContainer.shared.currentDateProvider())
        }
    }

    var generateAutofillPasswords: Factory<any GenerateAutofillPasswordsUseCase> {
        self { GenerateAutofillPasswords(generatePassword: UseCasesContainer.shared.generatePassword(),
                                         generateRandomWords: UseCasesContainer.shared.generateRandomWords(),
                                         generatePassphrase: UseCasesContainer.shared.generatePassphrase(),
                                         generateRuleCompliantPassword: GenerateRuleCompliantPassword(),
                                         resolvePasswordPolicy: UseCasesContainer.shared.resolvePasswordPolicy(),
                                         getOrganizationSettings: UseCasesContainer.shared
                                             .getOrganizationSettings(),
                                         localDataSource: RepositoryContainer.shared
                                             .localPasswordPreferencesDatasource(),
                                         logManager: self.logManager)
        }
    }
}
