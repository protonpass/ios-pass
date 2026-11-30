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
            switch viewModel.stage {
            case .importing:
                importFlow

            case .biometric:
                permissionView(biometricContent)

            case .autofill:
                permissionView(autofillContent)

            case .browserExtension:
                permissionView(browserExtensionContent)

            case .upsell:
                OnboardingView(mode: .upsell)
            }
        }
        .animation(.default, value: viewModel.stage)
    }
}

private extension OnboardingV3View {
    func permissionView(_ content: OnboardingV3PermissionView.Content) -> some View {
        OnboardingV3PermissionView(content: content,
                                   onAction: viewModel.goToNextStage,
                                   onNotNow: viewModel.goToNextStage)
            .environment(\.colorScheme, .dark)
    }

    var biometricContent: OnboardingV3PermissionView.Content {
        let biometryName = viewModel.biometryName ?? ""
        return .init(illustration: PassIcon.onboardingV3Biometric,
                     title: viewModel.hasStoredPasswords ?
                         #localized("Your data is in. Lock it.", bundle: .module) :
                         #localized("Lock your vault", bundle: .module),
                     message: viewModel.hasStoredPasswords ?
                         // swiftlint:disable:next line_length
                         #localized("Your passwords are now stored in Proton Pass. %@ makes sure only you can open them.",
                                    bundle: .module,
                                    biometryName) :
                         #localized("%@ makes sure only you can open Proton Pass.",
                                    bundle: .module,
                                    biometryName),
                     actionTitle: #localized("Turn on %@", bundle: .module, biometryName))
    }

    var autofillContent: OnboardingV3PermissionView.Content {
        .init(illustration: PassIcon.onboardingV3AutoFill,
              title: #localized("Fill passwords everywhere", bundle: .module),
              message: #localized("Your logins and codes can fill themselves in Safari and every app.",
                                  bundle: .module),
              actionTitle: #localized("Turn on AutoFill", bundle: .module))
    }

    var browserExtensionContent: OnboardingV3PermissionView.Content {
        .init(illustration: PassIcon.onboardingV3BrowserExtension,
              title: #localized("Access your passwords everywhere", bundle: .module),
              // swiftlint:disable:next line_length
              message: #localized("This phone fills your logins now. Add Proton Pass to your browser and your laptop does the same.",
                                  bundle: .module),
              actionTitle: #localized("Email me the link", bundle: .module))
    }

    var importFlow: some View {
        NavigationStack(path: $viewModel.importPath) {
            OnboardingV3ProviderListView(onSelect: viewModel.select,
                                         onCreateLogin: viewModel.createLogin,
                                         onSkip: viewModel.goToNextStage)
                .navigationDestination(for: OnboardingV3ImportRoute.self, destination: destination)
        }
        .tint(PassColor.textNorm)
        .environment(\.colorScheme, .dark)
    }

    @ViewBuilder
    func destination(for route: OnboardingV3ImportRoute) -> some View {
        switch route {
        case let .instructions(provider):
            OnboardingV3ImportInstructionsView(provider: provider,
                                               onStartImport: { viewModel.startImport(from: provider) },
                                               onEmailSteps: viewModel.goToNextStage)

        case .progress:
            OnboardingV3ImportProgressView(onContinue: viewModel.finishImport)

        case .firstLogin:
            OnboardingV3FirstLoginView(onSave: viewModel.save, onSkip: viewModel.goToNextStage)

        case .loginSaved:
            OnboardingV3LoginSavedView(logins: viewModel.savedLogins,
                                       canAddAnother: viewModel.canAddAnotherLogin,
                                       onContinue: viewModel.goToNextStage,
                                       onAddAnother: viewModel.addAnotherLogin)
        }
    }
}
