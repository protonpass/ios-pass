//
// HiddenPasswordRow.swift
// Proton Pass - Created on 05/11/2026.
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
import ProtonCoreUIFoundations
import SwiftUI

public struct HiddenPasswordRow: View {
    let iconColor: Color
    let showsAutofillHint: Bool

    public init(iconColor: Color, showsAutofillHint: Bool = true) {
        self.iconColor = iconColor
        self.showsAutofillHint = showsAutofillHint
    }

    public var body: some View {
        HStack(spacing: DesignConstant.sectionPadding) {
            ItemDetailSectionIcon(icon: IconProvider.key, color: iconColor)

            VStack(alignment: .leading, spacing: DesignConstant.sectionPadding / 4) {
                Text("Password", bundle: .module)
                    .sectionTitleText()

                Text(verbatim: String(repeating: "•", count: 12))
                    .sectionContentText()
                    .accessibilityHidden(true)

                Text(showsAutofillHint ? "Password hidden. You can still autofill it." : "Password hidden.",
                     bundle: .module)
                    .font(.footnote)
                    .foregroundStyle(PassColor.textWeak)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, DesignConstant.sectionPadding)
    }
}
