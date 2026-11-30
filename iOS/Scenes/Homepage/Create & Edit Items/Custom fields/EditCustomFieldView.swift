//
// EditCustomFieldView.swift
// Proton Pass - Created on 10/05/2023.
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

import DesignSystem
import Entities
import ProtonCoreUIFoundations
import Screens
import SwiftUI

struct EditCustomFieldView<Field: Hashable>: View {
    @Environment(\.totpAllowed) private var totpAllowed
    let focusedField: FocusState<Field?>.Binding
    let field: Field
    @State private var isRemoved = false
    let contentType: ItemContentType
    @Binding var value: CustomField

    var showIcon = true
    var roundedSection = true
    var onEditTitle: () -> Void
    var onRemove: () -> Void

    var body: some View {
        HStack(spacing: DesignConstant.sectionPadding) {
            if showIcon {
                ItemDetailSectionIcon(icon: value.type.icon)
            }

            VStack(alignment: .leading, spacing: DesignConstant.sectionPadding / 4) {
                Text(value.title)
                    .editableSectionTitleText(for: value.content)

                // Remove TextField from view's hierachy before removing the custom field
                // otherwise app crashes because of index of range error.
                // Looks like a SwiftUI bug
                // https://stackoverflow.com/a/67436121
                if isRemoved {
                    Text(verbatim: "Dummy text")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .opacity(0)
                } else {
                    let placeholder = value.title
                    switch value.type {
                    case .text:
                        TextField(placeholder, text: $value.content, axis: .vertical)
                            .focused(focusedField, equals: field)

                    case .totp:
                        if totpAllowed {
                            SensitiveTextField(text: $value.content,
                                               placeholder: placeholder,
                                               focusedField: focusedField,
                                               field: field,
                                               font: .body.monospacedFont(for: value.content))
                                .foregroundStyle(PassColor.textNorm)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            SensitiveText(value.content, font: .body.monospacedFont(for: value.content))
                                .foregroundStyle(PassColor.textNorm)
                        }

                    case .hidden:
                        SensitiveTextField(text: $value.content,
                                           placeholder: placeholder,
                                           focusedField: focusedField,
                                           field: field)
                            .foregroundStyle(PassColor.textNorm)

                    case .timestamp:
                        TimestampPicker(value: $value.content)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .animation(.default, value: isRemoved)

            CircleMenu(icon: IconProvider.threeDotsVertical,
                       iconColor: contentType.normMajor1Color,
                       backgroundColor: contentType.normMinor1Color,
                       accessibilityLabel: "Custom field menu") {
                Button(action: onEditTitle) {
                    Label(title: { Text("Edit name") },
                          icon: { IconProvider.pencil as Image })
                }

                Button(action: {
                    isRemoved.toggle()
                    onRemove()
                }, label: {
                    Label(title: { Text("Remove field") },
                          icon: { IconProvider.crossCircle as Image })
                })
            }
        }
        .padding(.horizontal, DesignConstant.sectionPadding)
        .if(roundedSection) { view in
            view
                .padding(.vertical, DesignConstant.sectionPadding)
                .roundedEditableSection()
        }
    }
}
