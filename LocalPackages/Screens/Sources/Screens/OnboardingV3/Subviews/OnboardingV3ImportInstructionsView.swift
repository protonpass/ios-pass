//
// OnboardingV3ImportInstructionsView.swift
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

struct OnboardingV3ImportInstructionsView: View {
    let provider: OnboardingV3Provider
    let onStartImport: () -> Void
    let onEmailSteps: () -> Void

    @State private var expandedScreenshot: Screenshot?

    struct Screenshot: Identifiable {
        let id: Int
        let image: Image
    }

    private let screenshots: [Screenshot] = [
        .init(id: 1, image: PassIcon.onboardingV3ExportStep1),
        .init(id: 2, image: PassIcon.onboardingV3ExportStep2),
        .init(id: 3, image: PassIcon.onboardingV3ExportStep3)
    ]

    var body: some View {
        if provider.supportsEasyImport {
            OnboardingV3Page(title: #localized("Transfer safely from %@", bundle: .module, provider.name)) {
                VStack(alignment: .leading, spacing: 24) {
                    steps {
                        step(1) { openProviderText }
                        step(2) { Text("Settings › Advanced › Start Export", bundle: .module) }
                        step(3) { Text("Choose Proton Pass, then confirm", bundle: .module) }
                    }
                    screenshotStrip
                    encryptionBanner
                }
            } buttons: {
                OnboardingV3ActionButtons(primaryTitle: #localized("Open %@", bundle: .module, provider.name),
                                          onPrimary: onStartImport)
            }
            .fullScreenCover(item: $expandedScreenshot) { screenshot in
                ExpandedScreenshot(image: screenshot.image)
            }
        } else {
            OnboardingV3Page(title: #localized("Import from %@", bundle: .module, provider.name)) {
                steps {
                    step(1) { Text("Open \(provider.name) and export your passwords", bundle: .module) }
                    step(2) { Text("Save the exported file on this phone", bundle: .module) }
                    step(3) { Text("In Proton Pass, go to Settings › Import and pick the file", bundle: .module) }
                }
            } buttons: {
                OnboardingV3ActionButtons(primaryTitle: #localized("Email me those steps", bundle: .module),
                                          onPrimary: onEmailSteps)
            }
        }
    }
}

private extension OnboardingV3ImportInstructionsView {
    var openProviderText: some View {
        Text("Open \(provider.icon.resizable()) \(provider.name) on this phone", bundle: .module)
    }

    func steps(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            OnboardingV3SectionHeader(title: #localized("Steps", bundle: .module))
            VStack(alignment: .leading, spacing: 12, content: content)
        }
    }

    func step(_ number: Int, @ViewBuilder text: () -> some View) -> some View {
        HStack(spacing: 9) {
            Text(verbatim: "\(number)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .frame(width: 25, height: 25)
                .background(PassColor.controlBrandFill, in: .circle)
                .accessibilityHidden(true)
            text()
                .font(.callout.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 6)
    }

    var screenshotStrip: some View {
        HStack(spacing: 16) {
            ForEach(screenshots) { screenshot in
                Button { expandedScreenshot = screenshot } label: {
                    screenshot.image
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .frame(maxWidth: 106)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Step \(screenshot.id) screenshot", bundle: .module))
            }
        }
        .frame(maxWidth: .infinity)
    }

    var encryptionBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.iphone")
                .font(.largeTitle)
                .frame(minWidth: 39)
                .foregroundStyle(PassColor.signalInfo)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text("Encrypted end-to-end", bundle: .module)
                    .font(.footnote.weight(.medium))
                Text("Nothing is written in plaintext and there is no file to delete afterwards.",
                     bundle: .module)
                    .font(.footnote)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(PassColor.textNorm)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PassColor.signalInfo.opacity(0.15), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .stroke(PassColor.signalInfo.opacity(0.25)))
    }
}

private struct ExpandedScreenshot: View {
    @Environment(\.dismiss) private var dismiss
    let image: Image

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black
                .ignoresSafeArea()
            image
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            Button(action: dismiss.callAsFunction) {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.15), in: .circle)
            }
            .accessibilityLabel(Text("Close", bundle: .module))
            .padding()
        }
        .onTapGesture(perform: dismiss.callAsFunction)
    }
}
