//
// OnboardingV3ViewModel.swift
// Proton Pass - Created on 19/11/2026.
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
import DIComposition
import Entities
import FactoryKit
import LocalAuthentication
import Observation

enum OnboardingV3ImportRoute: Hashable {
    case instructions(OnboardingV3Provider)
    case progress(OnboardingV3Provider)
    case firstLogin
    case loginSaved
}

struct OnboardingV3SavedLogin: Hashable {
    let title: String
    let username: String
}

@Observable
final class OnboardingV3ViewModel: DeinitPrintable {
    enum Stage: CaseIterable {
        case importing, biometric, autofill, browserExtension, upsell
    }

    static let everydayLoginGoal = 5

    var importPath: [OnboardingV3ImportRoute] = []
    private(set) var savedLogins: [OnboardingV3SavedLogin] = []
    private(set) var stage: Stage = .importing

    /// `nil` when the device has no usable biometry, in which case the biometric stage is skipped
    let biometryName: String?

    private let checkBiometryType = dependency(\UseCasesContainer.checkBiometryType)
    private let policy = dependency(\ToolingContainer.localAuthenticationEnablingPolicy)
    private var didImport = false

    var hasStoredPasswords: Bool {
        didImport || !savedLogins.isEmpty
    }

    var canAddAnotherLogin: Bool {
        savedLogins.count < Self.everydayLoginGoal
    }

    init() {
        let type = try? checkBiometryType(policy: policy)
        biometryName = if let type, type.usable {
            LocalAuthenticationMethodUiModel.biometric(type).title
        } else {
            nil
        }
    }

    deinit { print(deinitMessage) }

    func goToNextStage() {
        let stages = Stage.allCases.filter { $0 != .biometric || biometryName != nil }
        guard let index = stages.firstIndex(of: stage), stages.indices.contains(index + 1) else { return }
        importPath.removeAll()
        stage = stages[index + 1]
    }

    func select(_ provider: OnboardingV3Provider) {
        importPath.append(.instructions(provider))
    }

    func startImport(from provider: OnboardingV3Provider) {
        importPath.append(.progress(provider))
    }

    func finishImport() {
        didImport = true
        goToNextStage()
    }

    func createLogin() {
        importPath.append(.firstLogin)
    }

    func save(_ login: OnboardingV3SavedLogin) {
        savedLogins.append(login)
        importPath.append(.loginSaved)
    }

    func addAnotherLogin() {
        guard canAddAnotherLogin, importPath.last == .loginSaved else { return }
        importPath.removeLast()
    }
}
