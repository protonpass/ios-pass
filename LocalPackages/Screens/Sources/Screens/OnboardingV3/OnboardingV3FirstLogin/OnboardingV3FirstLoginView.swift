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

    @State private var viewModel = OnboardingV3FirstLoginViewModel()
    @State private var isPasswordVisible = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case website, username, password
    }

    private var isShowingSuggestions: Bool {
        focusedField == .website && !viewModel.website.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        OnboardingV3Page(title: #localized("Save your first login", bundle: .module),
                         // swiftlint:disable:next line_length
                         subtitle: #localized("Pick a site you sign in to often and add the password you already use there.",
                                              bundle: .module)) {
            VStack(alignment: .leading, spacing: 16) {
                OnboardingV3SectionHeader(title: #localized("Common websites", bundle: .module))
                chips
                if viewModel.service == .somethingElse {
                    websiteField
                }
                credentialFields
            }
            .animation(.default, value: viewModel.service == .somethingElse)
        } buttons: {
            OnboardingV3ActionButtons(primaryTitle: #localized("Save to my vault", bundle: .module),
                                      isPrimaryDisabled: !viewModel.canSave,
                                      onPrimary: save,
                                      secondaryTitle: #localized("Skip for now", bundle: .module),
                                      onSecondary: onSkip)
        }
        .onTapGesture { focusedField = nil }
        .task { await viewModel.loadPopularServices() }
    }
}

private extension OnboardingV3FirstLoginView {
    func save() {
        onSave(viewModel.makeLoginAndReset())
        isPasswordVisible = false
        focusedField = nil
    }

    func togglePasswordVisibility() {
        let wasFocused = focusedField == .password
        isPasswordVisible.toggle()
        guard wasFocused else { return }
        // Toggling swaps SecureField and TextField, so the focused field is removed. Setting focus in the
        // same update targets the field being removed; the Task defers it until the new field is rendered.
        Task { focusedField = .password }
    }

    var chips: some View {
        FlowLayout(spacing: 8) {
            ForEach(CommonService.allCases, id: \.self) { item in
                let isSelected = item == viewModel.service
                Button { viewModel.service = item } label: {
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
        .animation(.default, value: viewModel.service)
    }

    func pick(_ service: PopularService?) {
        if let service {
            viewModel.pick(service)
        }
        focusedField = .username
    }

    var websiteField: some View {
        field(icon: IconProvider.earth, label: #localized("Website", bundle: .module)) {
            TextField(text: $viewModel.website) { Text(verbatim: "https://") }
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focusedField, equals: .website)
                .submitLabel(.next)
                .onSubmit { pick(nil) }
        }
        .fieldCard()
        .dropdown(isPresented: isShowingSuggestions) {
            SuggestionDropdown(items: viewModel.suggestions, onSelect: pick) { service in
                suggestionRow(title: service.title, subtitle: service.domain) {
                    SquircleThumbnail(data: .initials(String(service.title.prefix(1)).uppercased()),
                                      tintColor: PassColor.controlBrandFill,
                                      backgroundColor: PassColor.controlBrandFill.opacity(0.2),
                                      height: 40)
                        .frame(width: 40)
                }
            } onSelectFooter: {
                pick(nil)
            } footer: {
                suggestionRow(title: #localized("Use \"%@\"",
                                                bundle: .module,
                                                viewModel.website.trimmingCharacters(in: .whitespaces)),
                              subtitle: #localized("Add it as typed", bundle: .module)) {
                    IconProvider.plus
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(PassColor.controlBrandFill)
                        .frame(width: 40, height: 40)
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(PassColor.textWeak, style: StrokeStyle(lineWidth: 1, dash: [3])))
                }
            }
        }
    }

    func suggestionRow(title: String, subtitle: String?, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 16) {
            icon()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title)
                    .foregroundStyle(PassColor.textNorm)
                if let subtitle {
                    Text(verbatim: subtitle)
                        .font(.subheadline)
                        .foregroundStyle(PassColor.textWeak)
                }
            }
            .lineLimit(1)
        }
    }

    var credentialFields: some View {
        VStack(spacing: 1) {
            field(icon: IconProvider.user, label: #localized("Username or email", bundle: .module)) {
                TextField(text: $viewModel.username) { Text("Add email or username", bundle: .module) }
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .username)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .password }
            }

            field(icon: IconProvider.key, label: #localized("Password", bundle: .module)) {
                HStack(spacing: 16) {
                    Group {
                        if isPasswordVisible {
                            TextField(text: $viewModel.password) { Text("Add password", bundle: .module) }
                        } else {
                            SecureField(text: $viewModel.password) { Text("Add password", bundle: .module) }
                        }
                    }
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .password)
                    .submitLabel(.done)
                    .onSubmit { focusedField = nil }

                    Button { togglePasswordVisibility() } label: {
                        passwordVisibilityIcon
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPasswordVisible ?
                        Text("Hide password", bundle: .module) :
                        Text("Show password", bundle: .module))
                }
            }
        }
        .fieldCard()
    }

    @ViewBuilder
    var passwordVisibilityIcon: some View {
        let icon = (isPasswordVisible ? IconProvider.eyeSlash : IconProvider.eye)
            .resizable()
            .scaledToFit()
            .frame(width: 20, height: 20)
            .foregroundStyle(PassColor.textNorm)
            .frame(width: 44, height: 44)
        if #available(iOS 26.0, *) {
            icon.glassEffect(.regular.interactive(), in: .circle)
        } else {
            icon.background(.white.opacity(0.1), in: .circle)
        }
    }

    func field(icon: Image, label: String, @ViewBuilder input: () -> some View) -> some View {
        HStack(spacing: 16) {
            icon
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
                .foregroundStyle(PassColor.controlBrandFill)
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

private extension View {
    func fieldCard() -> some View {
        background(PassColor.backgroundStrong, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(PassColor.borderWeak))
    }
}
