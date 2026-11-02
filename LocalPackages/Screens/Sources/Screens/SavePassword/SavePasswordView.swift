//
// SavePasswordView.swift
// Proton Pass - Created on 29/10/2026.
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
import DesignSystem
import Entities
import Macro
import ProtonCoreUIFoundations
import SwiftUI

public struct SavePasswordView: View {
    @State private var viewModel: SavePasswordViewModel
    private let onCreate: (UserUiModel) -> Void
    private let onSelect: (ItemUiModel) -> Void
    private let onClose: () -> Void

    public init(request: PasswordSaveRequest,
                users: [UserUiModel],
                selectedUser: UserUiModel,
                loadMatches: @escaping (UserUiModel) async throws -> [ItemUiModel],
                onCreate: @escaping (UserUiModel) -> Void,
                onSelect: @escaping (ItemUiModel) -> Void,
                onClose: @escaping () -> Void) {
        _viewModel = .init(wrappedValue: .init(request: request,
                                               users: users,
                                               selectedUser: selectedUser,
                                               loadMatches: loadMatches))
        self.onCreate = onCreate
        self.onSelect = onSelect
        self.onClose = onClose
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignConstant.sectionPadding) {
                SavePasswordTopBar(users: viewModel.users,
                                   selectedUser: $viewModel.selectedUser,
                                   onClose: onClose)

                Text("Save new password", bundle: .module)
                    .font(.title.bold())
                    .foregroundStyle(PassColor.textNorm)

                CreateNewItemCard(serviceName: viewModel.request.serviceName,
                                  title: viewModel.request.proposedTitle,
                                  username: viewModel.request.username,
                                  thumbnail: viewModel.newItemThumbnail,
                                  onCreate: {
                                      if let user = viewModel.selectedUser {
                                          onCreate(user)
                                      }
                                  })

                UpdateExistingItemSection(matches: viewModel.matches,
                                          onSelect: onSelect,
                                          onRetry: { Task { await viewModel.reloadMatches() } })
            }
            .padding()
        }
        .background(PassColor.backgroundNorm)
        .animation(.default, value: viewModel.matches)
        .task(id: viewModel.selectedUser) {
            await viewModel.reloadMatches()
        }
    }
}

private struct SavePasswordTopBar: View {
    let users: [UserUiModel]
    @Binding var selectedUser: UserUiModel?
    let onClose: () -> Void

    var body: some View {
        HStack {
            SavePasswordCloseButton(action: onClose)
            if users.count > 1 {
                UserAccountSelectionMenu(selectedUser: $selectedUser,
                                         users: users,
                                         allowNoSelection: false,
                                         alignment: .center)
                // Mirrors the close button so the switcher stays centred on screen
                SavePasswordCloseButton(action: {})
                    .hidden()
            }
        }
    }
}

private struct SavePasswordCloseButton: View {
    let action: () -> Void

    var body: some View {
        CircleButton(icon: IconProvider.cross,
                     iconColor: PassColor.loginInteractionNormMajor2,
                     backgroundColor: PassColor.loginInteractionNormMinor1,
                     accessibilityLabel: "Close",
                     action: action)
    }
}

private struct CreateNewItemCard: View {
    let serviceName: String
    let title: String
    let username: String
    let thumbnail: ItemThumbnailData
    let onCreate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Create new item for \(serviceName):", bundle: .module)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PassColor.textNorm)
                .padding(.bottom, DesignConstant.sectionPadding / 2)

            SavePasswordItemRow(thumbnail: thumbnail, title: title, username: username)
                .padding(.top, DesignConstant.sectionPadding)
                .padding(.bottom, 12)

            CapsuleTextButton(title: #localized("Create new item", bundle: .module),
                              titleColor: PassColor.loginInteractionNormMinor1,
                              backgroundColor: PassColor.loginInteractionNormMajor2,
                              height: 50,
                              action: onCreate)
                .padding(.top, DesignConstant.sectionPadding)
        }
        .padding()
        .roundedEditableSection()
    }
}

private struct UpdateExistingItemSection: View {
    let matches: FetchableObject<[ItemUiModel]>
    let onSelect: (ItemUiModel) -> Void
    let onRetry: () -> Void

    var body: some View {
        switch matches {
        case .fetching:
            ProgressView()
                .frame(maxWidth: .infinity)

        case let .fetched(items) where !items.isEmpty:
            VStack(alignment: .leading, spacing: 0) {
                Text("Update existing item", bundle: .module)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PassColor.textNorm)
                    .padding(.vertical, DesignConstant.sectionPadding)

                VStack(spacing: 12) {
                    ForEach(items) { item in
                        Button(action: { onSelect(item) }, label: {
                            HStack(spacing: DesignConstant.sectionPadding) {
                                SavePasswordItemRow(thumbnail: item.thumbnailData(),
                                                    title: item.title,
                                                    username: item.description)
                                IconProvider.chevronRight
                                    .resizable()
                                    .frame(width: 20, height: 20)
                                    .foregroundStyle(PassColor.textWeak)
                            }
                            .padding()
                            .roundedEditableSection()
                        })
                        .buttonStyle(.plain)
                    }
                }
            }

        case .fetched:
            EmptyView()

        case let .error(error):
            RetryableErrorView(mode: .defaultHorizontal, error: error, onRetry: onRetry)
        }
    }
}

private struct SavePasswordItemRow: View {
    let thumbnail: ItemThumbnailData
    let title: String
    let username: String

    var body: some View {
        HStack(spacing: DesignConstant.sectionPadding) {
            ItemSquircleThumbnail(data: thumbnail)

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .foregroundStyle(PassColor.textNorm)
                    .lineLimit(2)
                Text(verbatim: username)
                    .font(.callout)
                    .foregroundStyle(PassColor.textWeak)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
