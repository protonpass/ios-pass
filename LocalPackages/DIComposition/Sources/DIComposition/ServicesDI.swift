//
// ServicesDI.swift
// Proton Pass - Created on 07/07/2026.
// Copyright (c) 2026 Proton Technologies AG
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
import Core
import FactoryKit
import ProtonCoreAuthentication
@preconcurrency import ProtonCoreTelemetry
import Stores

public final class ServiceContainer: SharedContainer, AutoRegistering {
    @TaskLocal public static var shared = ServiceContainer()
    public let manager = ContainerManager()

    public func autoRegister() {
        manager.defaultScope = .singleton
    }
}

public extension ServiceContainer {
    @MainActor
    var paymentManager: Factory<PaymentsManager> {
        self {
            PaymentsManager(apiManager: ToolingContainer.shared.apiManager(),
                            userManager: ServiceContainer.shared.userManager(),
                            authManager: ToolingContainer.shared.authManager(),
                            mainKeyProvider: ToolingContainer.shared.mainKeyProvider(),
                            logger: ToolingContainer.shared.logger(),
                            transactionsObserver: ToolingContainer.shared.transactionsObserver())
        }
    }

    @MainActor
    var shareInviteService: Factory<any ShareInviteServiceProtocol> {
        self { ShareInviteService() }
    }

    var secureLinkManager: Factory<any SecureLinkManagerProtocol> {
        self { SecureLinkManager(dataSource: RepositoryContainer.shared.remoteSecureLinkDatasource(),
                                 userManager: ServiceContainer.shared.userManager()) }
    }
}

private extension ServiceContainer {
    var logManager: any LogManagerProtocol {
        ToolingContainer.shared.logManager()
    }

    var currentDateProvider: any CurrentDateProviderProtocol {
        ToolingContainer.shared.currentDateProvider()
    }

    var shareRepository: any ShareRepositoryProtocol {
        RepositoryContainer.shared.shareRepository()
    }

    var itemRepository: any ItemRepositoryProtocol {
        RepositoryContainer.shared.itemRepository()
    }

    var accessRepository: any AccessRepositoryProtocol {
        RepositoryContainer.shared.accessRepository()
    }
}

public extension ServiceContainer {
    var notificationService: Factory<any LocalNotificationServiceProtocol> {
        self { NotificationService(logManager: self.logManager) }
    }

    var dataMigrationManager: Factory<any DataMigrationManagerProtocol> {
        self { DataMigrationManager(datasource: RepositoryContainer.shared.localDataMigrationDatasource()) }
    }

    var credentialManager: Factory<any CredentialManagerProtocol> {
        self { CredentialManager(logManager: self.logManager) }
    }

    var userEventsSynchronizer: Factory<any UserEventsSynchronizerProtocol> {
        self {
            let container = RepositoryContainer.shared
            return UserEventsSynchronizer(localUserEventIdDatasource: container.localUserEventIdDatasource(),
                                          remoteUserEventsDatasource: container.remoteUserEventsDatasource(),
                                          itemRepository: container.itemRepository(),
                                          shareRepository: container.shareRepository(),
                                          accessRepository: container.accessRepository(),
                                          inviteRepository: container.inviteRepository(),
                                          folderRepository: container.folderRepository(),
                                          pendingAliasSynchronizer: self.pendingAliasSynchronizer(),
                                          passMonitorRepository: container.passMonitorRepository(),
                                          organizationRepository: container.organizationRepository(),
                                          simpleLoginNoteSynchronizer: self.simpleLoginNoteSynchronizer(),
                                          logManager: self.logManager)
        }
    }

    var coreEventsSynchronizer: Factory<any CoreEventsSynchronizerProtocol> {
        self {
            let container = RepositoryContainer.shared
            return CoreEventsSynchronizer(localDatasource: container.localCoreEventIdDatasource(),
                                          remoteDatasource: container.remoteCoreEventIdDatasource(),
                                          remoteUserDataSource: container.remoteUserDataDatasource(),
                                          userManager: self.userManager(),
                                          logManager: self.logManager)
        }
    }

    var syncEventLoop: Factory<SyncEventLoop> {
        self { SyncEventLoop(currentDateProvider: self.currentDateProvider,
                             userEventsSynchronizer: self.userEventsSynchronizer(),
                             coreEventsSynchronizer: self.coreEventsSynchronizer(),
                             userManager: self.userManager(),
                             logManager: self.logManager,
                             reachability: ServiceContainer.shared.reachabilityService()) }
    }

    var simpleLoginNoteSynchronizer: Factory<any SimpleLoginNoteSynchronizerProtocol> {
        self {
            SimpleLoginNoteSynchronizer(remoteDatasource: RepositoryContainer.shared.remoteAliasDatasource(),
                                        itemRepository: self.itemRepository,
                                        logManager: self.logManager)
        }
    }

    var pendingAliasSynchronizer: Factory<any PendingAliasSynchronizerProtocol> {
        self {
            let container = RepositoryContainer.shared
            return PendingAliasSynchronizer(accessRepository: container.accessRepository(),
                                            aliasRepository: container.aliasRepository(),
                                            itemRepository: self.itemRepository,
                                            logManager: self.logManager)
        }
    }

    @MainActor
    var fullSyncManager: Factory<FullSyncManager> {
        self { FullSyncManager(itemRepository: self.itemRepository,
                               shareRepository: self.shareRepository,
                               inviteRepository: RepositoryContainer.shared.inviteRepository(),
                               folderRepository: RepositoryContainer.shared.folderRepository(),
                               slNoteSynchronizer: ServiceContainer.shared.simpleLoginNoteSynchronizer(),
                               pendingAliasSynchronizer: ServiceContainer.shared.pendingAliasSynchronizer(),
                               refreshUserData: UseCasesContainer.shared.refreshUserData(),
                               deleteLocalDataBeforeFullSync: UseCasesContainer.shared
                                   .deleteLocalDataBeforeFullSync(),
                               getAndStoreLastEventId: UseCasesContainer.shared.getAndStoreLastEventId(),
                               logger: ToolingContainer.shared.logger()) }
    }

    @MainActor
    var appContentManager: Factory<AppContentManager> {
        self {
            let fullSyncManager = self.fullSyncManager()
            let manager = AppContentManager(itemRepository: self.itemRepository,
                                            shareRepository: self.shareRepository,
                                            inviteRepository: RepositoryContainer.shared.inviteRepository(),
                                            folderRepository: RepositoryContainer.shared.folderRepository(),
                                            userManager: self.userManager(),
                                            fullSyncManager: fullSyncManager,
                                            preferencesManager: ToolingContainer.shared.preferencesManager(),
                                            symmetricKeyProvider: DataContainer.shared.symmetricKeyProvider(),
                                            indexAllLoginItems: UseCasesContainer.shared.indexAllLoginItems(),
                                            indexItemsForSpotlight: UseCasesContainer.shared
                                                .indexItemsForSpotlight(),
                                            dedupShare: UseCasesContainer.shared.dedupShare(),
                                            logger: ToolingContainer.shared.logger(),
                                            loginMethod: DataContainer.shared.loginMethod())
            fullSyncManager.delegate = manager
            return manager
        }
    }

    @MainActor
    var upgradeChecker: Factory<any UpgradeCheckerProtocol> {
        self { UpgradeChecker(accessRepository: RepositoryContainer.shared.accessRepository(),
                              counter: self.appContentManager(),
                              totpChecker: RepositoryContainer.shared.itemRepository()) }
    }

    var databaseService: Factory<any DatabaseServiceProtocol> {
        self { DatabaseService() }
    }

    var reachabilityService: Factory<any ReachabilityServicing> {
        self { ReachabilityService() }
    }

    var userDefaultService: Factory<any UserDefaultPersistency> {
        self { UserDefaultService(appGroup: Constants.appGroup) }
    }

    var totpService: Factory<any TOTPServiceProtocol> {
        self { TOTPService(currentDateProvider: self.currentDateProvider) }
    }

    var totpManager: Factory<any TOTPManagerProtocol> {
        self { TOTPManager(logManager: self.logManager,
                           totpService: self.totpService()) }
            .unique
    }

    var cachedFavIconsManager: Factory<any CachedFavIconsManagerProtocol> {
        self { CachedFavIconsManager() }
    }

    var inAppNotificationManager: Factory<any InAppNotificationManagerProtocol> {
        self {
            let container = RepositoryContainer.shared
            return InAppNotificationManager(repository: container.inAppNotificationRepository(),
                                            timeDatasource: container.localNotificationTimeDatasource(),
                                            userManager: self.userManager(),
                                            logManager: self.logManager)
        }
    }

    var telemetryService: Factory<any TelemetryServiceProtocol> {
        self { TelemetryService.shared }
    }

    // periphery:ignore
    var abTestingManager: Factory<any ABTestingManagerProtocol> {
        self { ABTestingManager() }
    }

    var featureDiscoveryManager: Factory<any FeatureDiscoveryManagerProtocol> {
        self { FeatureDiscoveryManager(storage: kSharedUserDefaults,
                                       accessRepository: self.accessRepository,
                                       logManager: self.logManager) }
    }

    var cryptoService: Factory<any CryptoServiceProtocol> {
        self {
            CryptoService(remoteDatasource: RepositoryContainer.shared.remoteShareDatasource(),
                          localDatasource: RepositoryContainer.shared.localShareDatasource(),
                          groupRepository: RepositoryContainer.shared.groupRepository(),
                          logManager: self.logManager,
                          publicKeyRepository: RepositoryContainer.shared.publicKeyRepository(),
                          userManager: self.userManager())
        }
    }
}

// MARK: - User

public extension ServiceContainer {
    var userManager: Factory<any UserManagerProtocol> {
        self {
            UserManager(userDataDatasource: RepositoryContainer.shared.localUserDataDatasource())
        }
    }
}
