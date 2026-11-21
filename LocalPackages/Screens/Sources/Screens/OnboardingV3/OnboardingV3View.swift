//
// OnboardingV3View.swift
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

import DesignSystem
import Macro
import SwiftUI

public struct OnboardingV3View: View {
    @State private var viewModel = OnboardingV3ViewModel()

    public init() {}

    public var body: some View {
        Group {
            if viewModel.stage == .upsell {
                OnboardingView(mode: .upsell)
            } else {
                stageView
                    .environment(\.colorScheme, .dark)
            }
        }
        .animation(.default, value: viewModel.stage)
    }
}

private extension OnboardingV3View {
    @ViewBuilder
    var stageView: some View {
        switch viewModel.stage {
        case .importing:
            importFlow

        case .biometric:
            OnboardingV3PermissionView(illustration: PassIcon.onboardingV3Biometric,
                                       title: #localized("Your data is in. Lock it.", bundle: .module),
                                       // swiftlint:disable:next line_length
                                       message: #localized("Your passwords are now stored in Proton Pass. Face ID makes sure only you can open them.",
                                                           bundle: .module),
                                       actionTitle: #localized("Turn on Face ID", bundle: .module),
                                       onAction: viewModel.goToNextStage,
                                       onNotNow: viewModel.goToNextStage)

        case .autofill:
            OnboardingV3PermissionView(illustration: PassIcon.onboardingV3AutoFill,
                                       title: #localized("Fill passwords everywhere", bundle: .module),
                                       // swiftlint:disable:next line_length
                                       message: #localized("Your logins and codes can fill themselves in Safari and every app.",
                                                           bundle: .module),
                                       actionTitle: #localized("Turn on AutoFill", bundle: .module),
                                       onAction: viewModel.goToNextStage,
                                       onNotNow: viewModel.goToNextStage)

        case .browserExtension:
            OnboardingV3PermissionView(illustration: PassIcon.onboardingV3BrowserExtension,
                                       title: #localized("Access your passwords everywhere", bundle: .module),
                                       // swiftlint:disable:next line_length
                                       message: #localized("This phone fills your logins now. Add Proton Pass to your browser and your laptop does the same.",
                                                           bundle: .module),
                                       actionTitle: #localized("Email me the link", bundle: .module),
                                       onAction: viewModel.goToNextStage,
                                       onNotNow: viewModel.goToNextStage)

        case .upsell:
            EmptyView()
        }
    }

    var importFlow: some View {
        NavigationStack(path: $viewModel.importPath) {
            OnboardingV3ProviderListView(onSelect: viewModel.select,
                                         onCreateLogin: viewModel.createLogin,
                                         onSkip: viewModel.goToNextStage)
                .navigationDestination(for: OnboardingV3ImportRoute.self, destination: destination)
        }
        .tint(PassColor.textNorm)
    }

    @ViewBuilder
    func destination(for route: OnboardingV3ImportRoute) -> some View {
        switch route {
        case let .instructions(provider):
            OnboardingV3ImportInstructionsView(provider: provider,
                                               onStartImport: { viewModel.startImport(from: provider) },
                                               onEmailSteps: viewModel.goToNextStage)

        case .progress:
            OnboardingV3ImportProgressView(onContinue: viewModel.goToNextStage)

        case .firstLogin:
            OnboardingV3FirstLoginView(onSave: viewModel.save, onSkip: viewModel.goToNextStage)

        case .loginSaved:
            OnboardingV3LoginSavedView(logins: viewModel.savedLogins,
                                       onContinue: viewModel.goToNextStage,
                                       onAddAnother: viewModel.addAnotherLogin)
        }
    }
}
