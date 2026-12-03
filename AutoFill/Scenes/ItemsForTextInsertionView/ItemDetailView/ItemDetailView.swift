//
// ItemDetailView.swift
// Proton Pass - Created on 08/10/2024.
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

import DesignSystem
import Entities
import ProtonCoreUIFoundations
import SwiftUI

struct ItemDetailView: View {
    @Environment(\.dismiss) private var dismiss
    // periphery:ignore - read through its binding
    @State private var expandedMoreInfo = false
    let item: SelectedItem
    let selectedTextStream: SelectedTextStream

    var body: some View {
        VStack {
            Group {
                if case .note = item.content.type {
                    Text(item.content.title)
                        .font(.title.bold())
                        .foregroundStyle(PassColor.textNorm)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .padding(.bottom, DesignConstant.sectionPadding)
                } else {
                    ItemDetailTitleView(itemContent: item.content,
                                        vault: item.vault)
                        .padding(.bottom, 40)
                }
            }
            .onTapGesture {
                selectedTextStream.send(.init(value: item.content.title,
                                              item: item.content))
            }

            switch item.content.type {
            case .alias:
                AliasDetailView(.init(item: item, selectedTextStream: selectedTextStream))

            case .creditCard:
                CreditCardDetailView(.init(item: item, selectedTextStream: selectedTextStream))

            case .identity:
                IdentityDetailView(.init(item: item, selectedTextStream: selectedTextStream))

            case .login:
                LoginDetailView(.init(item: item, selectedTextStream: selectedTextStream),
                                isPasswordHidden: item.vault.passwordHidden)

            case .note:
                NoteDetailView(.init(item: item, selectedTextStream: selectedTextStream))

            case .sshKey:
                SshDetailView(.init(item: item, selectedTextStream: selectedTextStream))

            case .wifi:
                WifiDetailView(.init(item: item, selectedTextStream: selectedTextStream))

            case .custom:
                CustomDetailView(.init(item: item, selectedTextStream: selectedTextStream))
            }

            ItemDetailHistorySection(itemContent: item.content, action: nil)

            ItemDetailMoreInfoSection(isExpanded: $expandedMoreInfo,
                                      itemContent: item.content,
                                      vault: item.vault,
                                      onCopy: nil)
                .padding(.top, 24)
        }
        .padding()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                CircleButton(icon: IconProvider.chevronDown,
                             iconColor: item.content.type.normMajor2Color,
                             backgroundColor: item.content.type.normMinor1Color,
                             accessibilityLabel: "Close",
                             action: dismiss.callAsFunction)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .scrollViewEmbeded()
        .background(PassColor.backgroundNorm)
        .navigationStackEmbeded()
    }
}
