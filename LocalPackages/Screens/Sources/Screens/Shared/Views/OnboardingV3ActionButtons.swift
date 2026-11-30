//
// OnboardingV3ActionButtons.swift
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
import SwiftUI

struct OnboardingV3ActionButtons: View {
    let primaryTitle: String
    var isPrimaryDisabled = false
    let onPrimary: () -> Void
    var secondaryTitle: String?
    var onSecondary: () -> Void = {}

    var body: some View {
        VStack(spacing: 10) {
            CapsuleTextButton(title: primaryTitle,
                              titleColor: .white,
                              font: .body,
                              fontWeight: .semibold,
                              backgroundColor: PassColor.controlBrandFill,
                              height: 52,
                              action: onPrimary)
                .disabled(isPrimaryDisabled)
                .opacity(isPrimaryDisabled ? 0.5 : 1)

            if let secondaryTitle {
                CapsuleTextBorderedButton(title: secondaryTitle,
                                          titleColor: PassColor.textNorm,
                                          font: .body.weight(.semibold),
                                          borderColor: .white.opacity(0.3),
                                          height: 52,
                                          action: onSecondary)
            }
        }
        .padding(.horizontal, 36)
        .padding(.top, 24)
        .padding(.bottom, 8)
    }
}
