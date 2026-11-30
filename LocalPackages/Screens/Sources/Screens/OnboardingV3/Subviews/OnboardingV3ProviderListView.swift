//
// OnboardingV3ProviderListView.swift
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

struct OnboardingV3ProviderListView: View {
    let onSelect: (OnboardingV3Provider) -> Void
    let onCreateLogin: () -> Void
    let onSkip: () -> Void

    var body: some View {
        OnboardingV3Page(title: #localized("Give your passwords a safer home", bundle: .module),
                         subtitle: #localized("Importing is usually a tap or two. Pick where your passwords live now.",
                                              bundle: .module)) {
            providerList(OnboardingV3Provider.allCases)
        } buttons: {
            OnboardingV3ActionButtons(primaryTitle: #localized("Create a login", bundle: .module),
                                      onPrimary: onCreateLogin,
                                      secondaryTitle: #localized("Skip - I'll import later", bundle: .module),
                                      onSecondary: onSkip)
        }
    }
}

private extension OnboardingV3ProviderListView {
    func providerList(_ providers: [OnboardingV3Provider]) -> some View {
        VStack(spacing: 0) {
            ForEach(providers.indices, id: \.self) { index in
                if index > 0 {
                    Color.white.opacity(0.16)
                        .frame(height: 1)
                        .padding(.horizontal, 16)
                }
                row(for: providers[index])
            }
        }
        .background(PassColor.backgroundStrong,
                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    func row(for provider: OnboardingV3Provider) -> some View {
        Button { onSelect(provider) } label: {
            HStack(spacing: 8) {
                provider.icon
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                    .accessibilityHidden(true)
                Text(verbatim: provider.name)
                    .foregroundStyle(PassColor.textNorm)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if provider.supportsEasyImport {
                    easyImportTag
                        .padding(.trailing, 8)
                }
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(PassColor.textHint)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    var easyImportTag: some View {
        Text("Easy import", bundle: .module)
            .textCase(.uppercase)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(PassColor.textNorm)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(PassColor.signalSuccess.opacity(0.1), in: .capsule)
            .overlay(Capsule().stroke(PassColor.signalSuccess.opacity(0.2)))
    }
}
