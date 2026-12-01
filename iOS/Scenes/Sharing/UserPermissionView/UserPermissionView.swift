//
//
// UserPermissionView.swift
// Proton Pass - Created on 20/07/2023.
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
//

import DesignSystem
import Entities
import Macro
import ProtonCoreUIFoundations
import SwiftUI

struct UserPermissionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PathRouter.self) private var router: PathRouter
    @StateObject private var viewModel = UserPermissionViewModel()
    @State private var showMember: GroupInfo?
    @State private var showAccessSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Set access level")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(PassColor.textNorm)
            if viewModel.showsAccessSettings {
                AccessSettingsRow { showAccessSettings = true }
            }
            if viewModel.hasOnlyOneInvite,
               let invite = viewModel.invites.keys.first {
                emailDisplayView(invite: invite)
                roleList(invite: invite)
            } else {
                inviteeList
            }
            Spacer()
        }
        .animation(.default, value: viewModel.showsAccessSettings)
        .navigationBarBackButtonHidden(true)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(DesignConstant.sectionPadding)
        .navigationBarTitleDisplayMode(.inline)
        .background(PassColor.backgroundNorm)
        .toolbar { toolbarContent }
        .task {
            await viewModel.setUp()
        }
        .sheet(item: $showMember) { infos in
            GroupUsersInformationView(groupInfo: infos,
                                      currentUserEmail: viewModel.currentUserEmail)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAccessSettings) {
            AccessSettingsSheet(viewersCanSeePasswords: $viewModel.viewersCanSeePasswords,
                                managerAsAdmin: viewModel.managerAsAdmin)
        }
    }

    @ViewBuilder
    func butonDisplay(with permission: ShareRole) -> some View {
        if viewModel.selectedUserRole == permission {
            Circle()
                .fill(PassColor.interactionNormMajor1)
                .frame(width: 15, height: 15)
        }
    }
}

private struct AccessSettingsRow: View {
    let action: () -> Void

    var body: some View {
        OptionRow(action: action,
                  height: .tall,
                  horizontalPadding: 0,
                  content: {
                      Text("Access settings")
                          .font(.subheadline.bold())
                      Text("Set expiration policy and more.")
                          .font(.footnote)
                  },
                  leading: {
                      PassIcon.userLock
                          .resizable()
                          .scaledToFit()
                          .frame(width: 24, height: 24)
                          .foregroundStyle(PassColor.textWeak)
                          .padding(.trailing, 4)
                  },
                  trailing: { ChevronRight() })
            .foregroundStyle(PassColor.textNorm)
    }
}

private struct AccessSettingsSheet: View {
    @Binding var viewersCanSeePasswords: Bool
    let managerAsAdmin: Bool

    var body: some View {
        VStack(spacing: 20) {
            Text("Access settings")
                .navigationTitleText()

            Toggle(isOn: $viewersCanSeePasswords) {
                VStack(alignment: .leading) {
                    Text("Allow viewers to see passwords")
                        .foregroundStyle(PassColor.textNorm)
                    Text(managerAsAdmin ?
                        "Viewers can still autofill. Editors and managers always see passwords." :
                        "Viewers can still autofill. Editors and admins always see passwords.")
                        .font(.footnote)
                        .foregroundStyle(PassColor.textWeak)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .toggleStyle(SwitchToggleStyle.pass)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity)
        .background(PassColor.backgroundWeak)
        .presentationDragIndicator(.visible)
        .fittedPresentationDetent()
    }
}

// MARK: - Multiple Emails

private extension UserPermissionView {
    var inviteeList: some View {
        VStack {
            HStack {
                Text("Members")
                    .font(.headline)
                    .fontWeight(.bold) +
                    Text(verbatim: " (\(viewModel.invites.count))")
                    .font(.headline)
                    .fontWeight(.bold)

                Spacer()

                setAccessLevelMenu
            }
            .foregroundStyle(PassColor.textWeak)
            .frame(maxWidth: .infinity)

            inviteeList(for: viewModel.invites)
        }
        .frame(maxWidth: .infinity)
        .scrollViewEmbeded(maxWidth: .infinity)
    }

    var setAccessLevelMenu: some View {
        Menu {
            Section("Set access level for all members") {
                ForEach(ShareRole.allCases, id: \.self) { role in
                    Button(action: {
                        viewModel.setRoleForAll(with: role)
                    }, label: {
                        Text(role.title(managerAsAdmin: viewModel.managerAsAdmin))
                        Text(role.description(isItemSharing: viewModel.isItemSharing))
                    })
                }
            }
        } label: {
            let mixed = viewModel.hasMixedRoles
            let cornerRadius: CGFloat = mixed ? 12 : 8
            Label(mixed ? "Roles: **Mixed**" : "Set access level", systemImage: "chevron.down")
                .labelStyle(.rightIcon)
                .foregroundStyle(mixed ? PassColor.interactionNormMajor2 : PassColor.interactionNorm)
                .padding(12)
                .background(mixed ? PassColor.interactionNormMinor1 : .clear,
                            in: .rect(cornerRadius: cornerRadius))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(mixed ? .clear : PassColor.interactionNorm, lineWidth: 1))
        }
    }

    func inviteeList(for invites: [InviteRecommendationType: ShareRole]) -> some View {
        LazyVStack {
            ForEach(Array(invites.keys)) { invite in
                HStack(spacing: DesignConstant.sectionPadding) {
                    icon(invite: invite)
                    VStack(alignment: .leading, spacing: 4) {
                        rowName(invite: invite)

                        if let currentRole = viewModel.invites[invite] {
                            HStack {
                                Text(currentRole.title(managerAsAdmin: viewModel.managerAsAdmin))
                                    .foregroundStyle(PassColor.textWeak)
                            }
                        }
                    }

                    Spacer()
                    if let currentRole = viewModel.invites[invite] {
                        trailingView(invite: invite, currentRole: currentRole)
                    }
                }
            }
            .padding(.vertical, 8)
            .listRowSeparator(.hidden)
        }
    }

    func trailingView(invite: InviteRecommendationType, currentRole: ShareRole) -> some View {
        Menu(content: {
            ForEach(ShareRole.allCases, id: \.self) { role in
                Label(title: {
                    Button(action: {
                        viewModel.updateRole(for: invite, with: role)
                    }, label: {
                        Text(role.title(managerAsAdmin: viewModel.managerAsAdmin))
                        Text(role.description(isItemSharing: viewModel.isItemSharing))
                    })
                }, icon: {
                    if currentRole == role {
                        Image(systemName: "checkmark")
                    }
                })
            }
        }, label: { IconProvider.threeDotsVertical
            .resizable()
            .scaledToFit()
            .frame(width: 24, height: 24)
            .foregroundStyle(PassColor.textWeak)
        })
    }
}

// MARK: - Single Email

private extension UserPermissionView {
    func emailDisplayView(invite: InviteRecommendationType) -> some View {
        HStack(spacing: DesignConstant.sectionPadding) {
            icon(invite: invite)
            VStack(alignment: .leading, spacing: 4) {
                rowName(invite: invite)
            }
        }
        .frame(height: 60)
    }
}

private extension UserPermissionView {
    func roleList(invite: InviteRecommendationType) -> some View {
        VStack(spacing: 12) {
            ForEach(ShareRole.allCases.reversed(), id: \.self) { role in
                Button {
                    viewModel.updateRole(for: invite, with: role)
                } label: {
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(role.title(managerAsAdmin: viewModel.managerAsAdmin))
                                .foregroundStyle(PassColor.textNorm)
                                .padding(.bottom, 2)

                            Text(role.description(isItemSharing: viewModel.isItemSharing))
                                .foregroundStyle(PassColor.textWeak)
                        }
                        Spacer()

                        Circle()
                            .strokeBorder(viewModel.selectedUserRole == role ? PassColor
                                .interactionNormMajor1 : PassColor.textWeak,
                                lineWidth: 2)
                            .overlay(butonDisplay(with: role))
                            .frame(width: 24, height: 24)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cornerRadius(16)
                    .contentShape(.rect)
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(viewModel.selectedUserRole == role ? PassColor
                            .interactionNormMajor1
                            : PassColor.textWeak,
                            lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.default, value: viewModel.selectedUserRole)
    }

    func icon(invite: InviteRecommendationType) -> some View {
        SquircleThumbnail(data: invite
            .isEmail ? .initials(invite.name.initials()) : .icon(IconProvider.users),
            tintColor: PassColor.interactionNormMajor2,
            backgroundColor: PassColor.interactionNormMinor1)
    }

    @ViewBuilder
    func rowName(invite: InviteRecommendationType) -> some View {
        if case let .group(info) = invite {
            ViewThatFits {
                HStack {
                    Text(invite.name)
                    memberCountText(invite: invite, info: info)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(invite.name)
                    memberCountText(invite: invite, info: info)
                }
            }
            .foregroundStyle(PassColor.textNorm)
        } else {
            Text(invite.name)
                .foregroundStyle(PassColor.textNorm)
        }
    }

    @ViewBuilder
    func memberCountText(invite: InviteRecommendationType, info: GroupInfo) -> some View {
        if let memberCount = invite.memberCount {
            ParenthesizedText(content: #localized("%lld member(s)", memberCount),
                              contentColor: memberCount == 0 ?
                                  PassColor.textNorm : PassColor.interactionNormMajor2)
                .onTapGesture {
                    if memberCount > 0 {
                        showMember = info
                    }
                }
        }
    }
}

private extension UserPermissionView {
    @ToolbarContentBuilder
    var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            CircleButton(icon: IconProvider.chevronLeft,
                         iconColor: PassColor.interactionNormMajor2,
                         backgroundColor: PassColor.interactionNormMinor1,
                         accessibilityLabel: "Go back",
                         action: dismiss.callAsFunction)
        }

        ToolbarItem(placement: .topBarTrailing) {
            DisablableCapsuleTextButton(title: #localized("Continue"),
                                        titleColor: PassColor.textInvert,
                                        disableTitleColor: PassColor.textHint,
                                        backgroundColor: PassColor.interactionNormMajor1,
                                        disableBackgroundColor: PassColor.interactionNormMinor1,
                                        disabled: !viewModel.canContinue,
                                        action: { router.navigate(to: .shareSummary) })
        }
    }
}

#Preview("UserPermissionView Preview") {
    UserPermissionView()
}
