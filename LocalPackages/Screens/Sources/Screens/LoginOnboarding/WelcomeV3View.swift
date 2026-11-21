//
// WelcomeV3View.swift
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
import ProtonCoreUIFoundations
import SwiftUI

public struct WelcomeV3View: View {
    @State private var currentPage = 0

    public enum Action {
        case logIn, signUp
    }

    private let onAction: (Action) -> Void

    public init(onAction: @escaping (Action) -> Void) {
        self.onAction = onAction
    }

    struct Slide {
        let title: LocalizedStringKey
        let subtitle: LocalizedStringKey
        let image: Image
    }

    private let slides: [Slide] = [
        Slide(title: "All your passwords.",
              subtitle: "Securely in one place and protected by the most trusted name in privacy.",
              image: PassIcon.onboardingV3Welcome),
        Slide(title: "Protect your inbox.",
              subtitle: "Use Hide-My-Email aliases against phishing threats.",
              image: PassIcon.secondLoginScreen),
        Slide(title: "Stay Informed.",
              subtitle: "Get alerts when your email is found on the Dark web.",
              image: PassIcon.thirdLoginScreen),
        Slide(title: "Secure sharing.",
              subtitle: "Share passwords and sensitive information securely and effortlessly.",
              image: PassIcon.fourthLoginScreen)
    ]

    public var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $currentPage) {
                ForEach(slides.indices, id: \.self) { index in
                    slide(slides[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            pageIndicators
                .padding(.top, 24)

            VStack(spacing: 10) {
                CapsuleTextButton(title: #localized("Create an account", bundle: .module),
                                  titleColor: .white,
                                  font: .body,
                                  fontWeight: .semibold,
                                  backgroundColor: PassColor.controlBrandFill,
                                  height: 52,
                                  action: { onAction(.signUp) })
                CapsuleTextBorderedButton(title: #localized("Sign in", bundle: .module),
                                          titleColor: PassColor.textNorm,
                                          font: .body.weight(.semibold),
                                          borderColor: .white.opacity(0.3),
                                          height: 52,
                                          action: { onAction(.logIn) })
            }
            .padding(.horizontal, 36)
            .padding(.top, 48)

            IconProvider.footer
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .foregroundStyle(PassColor.textNorm)
                .frame(height: 20)
                .padding(.vertical, 32)
        }
        .background(BlurredGradientBlobsBackground())
        .environment(\.colorScheme, .dark)
    }
}

private extension WelcomeV3View {
    func slide(_ slide: Slide) -> some View {
        ZStack(alignment: .bottom) {
            slide.image
                .resizable()
                .scaledToFit()
                .mask(bottomFade)
                .padding(.top, 56)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .accessibilityHidden(true)

            VStack(spacing: 8) {
                Text(slide.title, bundle: .module)
                    .font(.largeTitle.bold())
                Text(slide.subtitle, bundle: .module)
                    .font(.title2.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(PassColor.textNorm)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 36)
        }
    }

    var bottomFade: LinearGradient {
        let stops: [Gradient.Stop] = [.init(color: .black, location: 0.45), .init(color: .clear, location: 0.8)]
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }

    var pageIndicators: some View {
        HStack(spacing: 12) {
            ForEach(slides.indices, id: \.self) { index in
                Circle()
                    .fill(index == currentPage ? PassColor.controlBrandFill : .white.opacity(0.2))
                    .frame(width: 10, height: 10)
            }
        }
        .animation(.default, value: currentPage)
        .accessibilityHidden(true)
    }
}
