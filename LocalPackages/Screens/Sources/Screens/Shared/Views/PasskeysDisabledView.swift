//
// PasskeysDisabledView.swift
// Proton Pass - Created on 08/09/2026.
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

public struct PasskeysDisabledView: View {
    private let onCancel: () -> Void

    public init(onCancel: @escaping () -> Void) {
        self.onCancel = onCancel
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                PassColor.backgroundNorm
                    .ignoresSafeArea()

                VStack(spacing: 8) {
                    Text("Passkeys are disabled", bundle: .module)
                        .font(.headline)
                        .foregroundStyle(PassColor.textNorm)
                    Text("Your organization doesn't allow saving passkeys in Proton Pass.",
                         bundle: .module)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(PassColor.textWeak)
                        .padding(.horizontal, 32)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onCancel) {
                        Text("Cancel", bundle: .module)
                            .foregroundStyle(PassColor.interactionNormMajor2)
                    }
                }

                ToolbarItem(placement: .principal) {
                    Text("Create passkey", bundle: .module)
                        .fontWeight(.bold)
                        .foregroundStyle(PassColor.textNorm)
                }
            }
        }
    }
}
