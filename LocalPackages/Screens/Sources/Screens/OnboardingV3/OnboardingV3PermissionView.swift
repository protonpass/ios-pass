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
    let illustration: Image
    let title: String
    let message: String
    let actionTitle: String
    let onAction: () -> Void
    let onNotNow: () -> Void

    private static let edgeFade: [Gradient.Stop] = [
        .init(color: .clear, location: 0),
        .init(color: .black, location: 0.12),
        .init(color: .black, location: 0.88),
        .init(color: .clear, location: 1)
    ]

    var body: some View {
        VStack(spacing: 0) {
            illustration
                .resizable()
                .scaledToFit()
                .mask(LinearGradient(stops: Self.edgeFade, startPoint: .top, endPoint: .bottom))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title)
                    .font(.largeTitle.bold())
                    .minimumScaleFactor(0.7)
                Text(verbatim: message)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(PassColor.textNorm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.top, 24)

            OnboardingV3ActionButtons(primaryTitle: actionTitle,
                                      onPrimary: onAction,
                                      secondaryTitle: #localized("Not now", bundle: .module),
                                      onSecondary: onNotNow)
                .padding(.top, 8)
        }
        .background(BlurredGradientBlobsBackground())
    }
}
