//
// OnboardingV3FirstLoginView.swift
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
import Entities
import Macro
import ProtonCoreUIFoundations
import SwiftUI

struct OnboardingV3FirstLoginView: View {
    let onSave: (OnboardingV3SavedLogin) -> Void
    let onSkip: () -> Void

    @State private var website: Website = .google
    @State private var customWebsite = ""
    @State private var username = ""
    @State private var password = ""
    @State private var isPasswordVisible = false

    enum Website: CaseIterable {
        case google, netflix, instagram, payPal, spotify, amazon, somethingElse

        var name: String {
            switch self {
            case .google: "Google"
            case .netflix: "Netflix"
            case .instagram: "Instagram"
            case .payPal: "PayPal"
            case .spotify: "Spotify"
            case .amazon: "Amazon"
            case .somethingElse: #localized("Something else", bundle: .module)
            }
        }
    }

    private var websiteName: String {
        website == .somethingElse ? customWebsite.trimmingCharacters(in: .whitespaces) : website.name
    }

    private var canSave: Bool {
        !websiteName.isEmpty && !username.isEmpty && !password.isEmpty
    }

    var body: some View {
        OnboardingV3Page(title: #localized("Save your first login", bundle: .module),
                         // swiftlint:disable:next line_length
                         subtitle: #localized("Pick a site you sign in to often and add the password you already use there.",
                                              bundle: .module)) {
            VStack(alignment: .leading, spacing: 16) {
                OnboardingV3SectionHeader(title: #localized("Common websites", bundle: .module))
                chips
                fields
            }
        } buttons: {
            OnboardingV3ActionButtons(primaryTitle: #localized("Save to my vault", bundle: .module),
                                      isPrimaryDisabled: !canSave,
                                      onPrimary: save,
                                      secondaryTitle: #localized("Skip for now", bundle: .module),
                                      onSecondary: onSkip)
        }
    }
}

private extension OnboardingV3FirstLoginView {
    func save() {
        onSave(.init(website: websiteName, username: username))
        customWebsite = ""
        username = ""
        password = ""
        isPasswordVisible = false
    }

    var chips: some View {
        FlowLayout(spacing: 8) {
            ForEach(Website.allCases, id: \.self) { item in
                let isSelected = item == website
                Button { website = item } label: {
                    Text(verbatim: item.name)
                        .font(.subheadline.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? .white : PassColor.textNorm)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(isSelected ? PassColor.controlBrandFill : Color.white.opacity(0.08),
                                    in: .capsule)
                        .overlay(Capsule().stroke(isSelected ? .clear : Color.white.opacity(0.1)))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .animation(.default, value: website)
    }

    var fields: some View {
        VStack(spacing: 1) {
            if website == .somethingElse {
                field(icon: IconProvider.earth, label: #localized("Website", bundle: .module)) {
                    TextField(text: $customWebsite) { EmptyView() }
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }

            field(icon: IconProvider.user, label: #localized("Username or email", bundle: .module)) {
                TextField(text: $username) { EmptyView() }
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            field(icon: IconProvider.key, label: #localized("Password", bundle: .module)) {
                HStack(spacing: 16) {
                    Group {
                        if isPasswordVisible {
                            TextField(text: $password) { EmptyView() }
                        } else {
                            SecureField(text: $password) { EmptyView() }
                        }
                    }
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                    Button { isPasswordVisible.toggle() } label: {
                        (isPasswordVisible ? IconProvider.eyeSlash : IconProvider.eye)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                            .foregroundStyle(PassColor.textNorm)
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.1), in: .circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPasswordVisible ?
                        Text("Hide password", bundle: .module) :
                        Text("Show password", bundle: .module))
                }
            }
        }
        .background(PassColor.backgroundStrong, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
            .stroke(PassColor.borderWeak))
        .animation(.default, value: website == .somethingElse)
    }

    func field(icon: Image, label: String, @ViewBuilder input: () -> some View) -> some View {
        HStack(spacing: 16) {
            icon
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
                .foregroundStyle(ItemContentType.login.normMajor2Color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: label)
                    .font(.subheadline)
                    .foregroundStyle(PassColor.textWeak)
                input()
                    .foregroundStyle(PassColor.textNorm)
                    .accessibilityLabel(label)
            }
        }
        .padding(16)
        .frame(minHeight: 76)
    }
}
