//
// OnboardingV3Page.swift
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

struct OnboardingV3Page<Content: View, Buttons: View>: View {
    private let title: String
    private let subtitle: String?
    private let content: Content
    private let buttons: Buttons
    @State private var keyboardHeight: CGFloat = 0
    @State private var bottomInset: CGFloat = 0

    init(title: String,
         subtitle: String? = nil,
         @ViewBuilder content: () -> Content,
         @ViewBuilder buttons: () -> Buttons) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
        self.buttons = buttons()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verbatim: title)
                        .font(.largeTitle.bold())
                        .fixedSize(horizontal: false, vertical: true)
                    if let subtitle {
                        Text(verbatim: subtitle)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                content
            }
            .foregroundStyle(PassColor.textNorm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomInset = $0 }
        // Buttons stay pinned behind the keyboard, so the margin keeps content scrollable above it
        .contentMargins(.bottom, max(keyboardHeight - bottomInset, 0), for: .scrollContent)
        .safeAreaInset(edge: .bottom) {
            buttons
                .background {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .mask {
                            LinearGradient(stops: [
                                .init(color: .clear, location: 0),
                                .init(color: .black, location: 0.45)
                            ],
                            startPoint: .top,
                            endPoint: .bottom)
                        }
                        .padding(.top, -48)
                        .ignoresSafeArea(edges: .bottom)
                }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) {
            keyboardHeight = ($0.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect)?.height ?? 0
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardHeight = 0
        }
        .background(BlurredGradientBlobsBackground())
        .toolbarBackground(.hidden, for: .navigationBar)
    }
}

struct OnboardingV3SectionHeader: View {
    let title: String

    var body: some View {
        Text(verbatim: title)
            .textCase(.uppercase)
            .font(.caption.weight(.semibold))
            .foregroundStyle(PassColor.textNorm)
            .accessibilityAddTraits(.isHeader)
    }
}
