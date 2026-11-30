//
// OnboardingV3PermissionView.swift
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

struct OnboardingV3PermissionView: View {
    struct Content {
        let illustration: Image
        let title: String
        let message: String
        let actionTitle: String
    }

    let content: Content
    let onAction: () -> Void
    let onNotNow: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            content.illustration
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: content.title)
                    .font(.largeTitle.bold())
                    .minimumScaleFactor(0.7)
                Text(verbatim: content.message)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(PassColor.textNorm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 24)

            OnboardingV3ActionButtons(primaryTitle: content.actionTitle,
                                      onPrimary: onAction,
                                      secondaryTitle: #localized("Not now", bundle: .module),
                                      onSecondary: onNotNow)
                .padding(.top, 8)
        }
        .background(BlurredGradientBlobsBackground())
    }
}
