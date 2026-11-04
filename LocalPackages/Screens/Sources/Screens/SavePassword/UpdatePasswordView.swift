//
// UpdatePasswordView.swift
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

public struct UpdatePasswordView: View {
    @State private var isUpdating = false
    private let item: ItemUiModel
    private let onUpdate: () async -> Void
    private let onClose: () -> Void

    public init(item: ItemUiModel,
                onUpdate: @escaping () async -> Void,
                onClose: @escaping () -> Void) {
        self.item = item
        self.onUpdate = onUpdate
        self.onClose = onClose
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignConstant.sectionPadding) {
                Text(verbatim: item.title)
                    .font(.title.bold())
                    .foregroundStyle(PassColor.textNorm)

                VStack(spacing: 0) {
                    UpdatePasswordRow(icon: IconProvider.user,
                                      title: #localized("Username or email", bundle: .module),
                                      value: item.description)
                    PassDivider()
                    UpdatePasswordRow(icon: IconProvider.key,
                                      title: #localized("Password", bundle: .module),
                                      value: String(repeating: "•", count: 12))
                }
                .roundedDetailSection()

                if let url = item.url {
                    UpdatePasswordRow(icon: IconProvider.earth,
                                      title: #localized("Website", bundle: .module),
                                      value: url)
                        .roundedDetailSection()
                }
            }
            .padding()
        }
        .background(PassColor.backgroundNorm)
        .toolbar { toolbarContent }
        .navigationStackEmbeded()
    }

    private func update() {
        isUpdating = true
        Task {
            await onUpdate()
            isUpdating = false
        }
    }
}

private extension UpdatePasswordView {
    @ToolbarContentBuilder
    var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            CircleButton(icon: IconProvider.cross,
                         iconColor: PassColor.loginInteractionNormMajor2,
                         backgroundColor: PassColor.loginInteractionNormMinor1,
                         accessibilityLabel: "Close",
                         action: onClose)
                .disabled(isUpdating)
        }

        ToolbarItem(placement: .topBarTrailing) {
            if isUpdating {
                ProgressView()
            } else {
                CapsuleTextButton(title: #localized("Update", bundle: .module),
                                  titleColor: PassColor.textInvert,
                                  backgroundColor: PassColor.loginInteractionNormMajor1,
                                  maxWidth: nil,
                                  action: update)
            }
        }
    }
}

private struct UpdatePasswordRow: View {
    let icon: Image
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: DesignConstant.sectionPadding) {
            ItemDetailSectionIcon(icon: icon)
            VStack(alignment: .leading, spacing: DesignConstant.sectionPadding / 4) {
                Text(verbatim: title)
                    .sectionTitleText()

                if value.isEmpty {
                    Text("Empty", bundle: .module)
                        .placeholderText()
                } else {
                    Text(verbatim: value)
                        .sectionContentText()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
    }
}
