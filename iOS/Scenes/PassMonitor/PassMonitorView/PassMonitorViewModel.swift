//
//
// PassMonitorViewModel.swift
// Proton Pass - Created on 29/02/2024.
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
//

import Client
import Combine
import Core
import DIComposition
import Entities
import FactoryKit
import Foundation
import Macro
import Screens
import UIKit

@MainActor
final class PassMonitorViewModel: ObservableObject {
    @Published private(set) var weaknessStats: WeaknessStats?
    @Published private(set) var breaches: UserBreaches?
    @Published private(set) var numberOfBreaches = 0
    @Published private(set) var isSentinelEligible = false
    @Published private(set) var plan: Plan?
    @Published var isSentinelActive = false
    @Published private(set) var updatingSentinel = false
    @Published var showSentinelSheet = false
    @Published private(set) var latestBreachInfo: LatestBreachDomainInfo?

    private let logger = dependency(\ToolingContainer.logger)
    private let userSettingsRepository = dependency(\RepositoryContainer.userSettingsRepository)
    private let router = dependency(\RouterContainer.mainUIKitSwiftUIRouter)
    private let passMonitorRepository = dependency(\RepositoryContainer.passMonitorRepository)
    private let monitorStateStream = dependency(\DataContainer.monitorStateStream)
    private let toggleSentinel = dependency(\UseCasesContainer.toggleSentinel)
    private let getSentinelStatus = dependency(\UseCasesContainer.getSentinelStatus)
    private let accessRepository = dependency(\RepositoryContainer.accessRepository)
    private let refreshAccessAndMonitorState = dependency(\UseCasesContainer.refreshAccessAndMonitorState)
    let addTelemetryEvent = dependency(\UseCasesContainer.addTelemetryEvent)
    @LazyInjected(\ServiceContainer.userManager) private var userManager
    @LazyInjected(\UseCasesContainer.getFeatureFlagStatus) private var getFeatureFlagStatus

    var weaknessKinds: [WeaknessKind] {
        let isCompromisedPasswordsEnabled = getFeatureFlagStatus(for: FeatureFlagType.passCompromisedPasswords)
        return WeaknessKind.allCases
            .filter { $0 != .compromisedPassword || isCompromisedPasswordsEnabled }
            .sorted()
    }

    private var refreshingTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    init() {
        setUp()
    }

    func refresh(fromView: Bool = false) async {
        do {
            try Task.checkCancellation()
            breaches = nil
            let userId = try await userManager.getActiveUserId()
            try await refreshAccessAndMonitorState(userId: userId)
            if fromView {
                addTelemetryEvent(with: .monitorDisplayHome)
            }
        } catch {
            handle(error: error)
        }
    }

    func showSecurityWeakness(filter: MonitorListSection) {
        router.present(for: .securityDetail(filter))
        if let eventType = filter.telemetryEventType {
            addTelemetryEvent(with: eventType)
        }
    }

    var showsDarkWebMonitorInDetailPane: Bool {
        UIDevice.current.isIpad && UIApplication.shared.hasRegularWidth
    }

    func showDarkWebMonitorInDetailPane(_ breaches: UserBreaches) {
        router.present(for: .darkWebMonitorHome(breaches))
    }

    func sentinelSheetAction() {
        if !isSentinelEligible {
            upsell(entryPoint: .sentinel)
        } else {
            showSentinelSheet = false
            toggleSentinelState()
        }
    }

    var darkWebMonitorAccess: FeatureAccess {
        plan?.darkWebMonitorAccess ?? .allowed
    }

    func access(for kind: WeaknessKind) -> FeatureAccess {
        plan?.monitorAccess(for: kind) ?? .allowed
    }

    func upsell(entryPoint: UpsellEntry, access: FeatureAccess = .upsell) {
        switch access {
        case .allowed:
            return

        case .upsell:
            router.present(for: .upselling(entryPoint.defaultConfiguration))

        case .b2bUpsell(canUpgrade: true):
            let plan = plan?.internalName ?? ""
            router.navigate(to: .urlPage(urlString:
                "https://account.proton.me/pass/dashboard?plan=\(plan)&target=compare"))

        case .b2bUpsell(canUpgrade: false):
            let message =
                #localized("This feature is not supported in your plan. Contact your admin to gain access.")
            router.display(element: .infosMessage(message))
        }
    }
}

// MARK: - Sentinel

extension PassMonitorViewModel {
    func toggleSentinelState() {
        Task { [weak self] in
            guard let self else {
                return
            }
            defer {
                updatingSentinel = false
            }
            do {
                updatingSentinel = true
                isSentinelActive = try await toggleSentinel()
            } catch PassError.sentinelNotEligible {
                router.present(for: .upselling(.essentials))
            } catch {
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func showSentinelInformation() {
        router.navigate(to: .urlPage(urlString: "https://proton.me/support/proton-sentinel"))
    }
}

private extension PassMonitorViewModel {
    func setUp() {
        refreshUserStatus()

        passMonitorRepository.weaknessStats
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] newValue in
                guard let self else {
                    return
                }
                weaknessStats = newValue
            }.store(in: &cancellables)

        passMonitorRepository.userBreaches
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newValue in
                guard let self else { return }
                breaches = newValue
            }
            .store(in: &cancellables)

        userManager.currentActiveUser
            .compactMap(\.?.user.ID)
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else {
                    return
                }
                refreshUserStatus()
            }
            .store(in: &cancellables)

        accessRepository.didUpdateToNewPlan
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else {
                    return
                }
                refreshUserStatus()
            }
            .store(in: &cancellables)

        monitorStateStream
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] state in
                guard let self else { return }
                numberOfBreaches = state.breachCount ?? 0
                latestBreachInfo = state.latestBreachDomainInfo
            }.store(in: &cancellables)

        passMonitorRepository.darkWebDataSectionUpdate
            .receive(on: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                guard let self else { return }
                refreshingTask?.cancel()
                refreshingTask = Task { [weak self] in
                    guard let self else {
                        return
                    }
                    if Task.isCancelled {
                        return
                    }
                    await refresh()
                }
            }.store(in: &cancellables)
    }

    func refreshUserStatus() {
        Task { [weak self] in
            guard let self else {
                return
            }
            do {
                let userId = try await userManager.getActiveUserId()
                let settings = await userSettingsRepository.getSettings(for: userId)
                isSentinelEligible = settings.highSecurity.eligible
                plan = try await accessRepository.getPlan(userId: nil)
                isSentinelActive = await getSentinelStatus()
                await refresh()
            } catch {
                handle(error: error)
            }
        }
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
