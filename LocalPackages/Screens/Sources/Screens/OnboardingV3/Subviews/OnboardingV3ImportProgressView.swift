//
// OnboardingV3ImportProgressView.swift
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
import Entities
import Macro
import SwiftUI

struct OnboardingV3ImportProgressView: View {
    let onContinue: () -> Void

    @State private var importedCount = 0

    struct Category {
        let type: ItemContentType
        let title: String
        let total: Int
    }

    private let categories: [Category] = [
        .init(type: .login, title: #localized("Logins", bundle: .module), total: 243),
        .init(type: .note, title: #localized("Secure notes", bundle: .module), total: 12),
        .init(type: .creditCard, title: #localized("Credit cards", bundle: .module), total: 4),
        .init(type: .identity, title: #localized("Identities", bundle: .module), total: 10)
    ]

    private var totalCount: Int {
        categories.reduce(0) { $0 + $1.total }
    }

    private var isComplete: Bool {
        importedCount >= totalCount
    }

    var body: some View {
        OnboardingV3Page(title: isComplete ? #localized("Import complete", bundle: .module) :
            #localized("Importing...", bundle: .module)) {
                VStack(alignment: .leading, spacing: 36) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(verbatim: isComplete ?
                            #localized("%1$lld of %2$lld items · done", bundle: .module, importedCount,
                                       totalCount) :
                            #localized("%1$lld of %2$lld items", bundle: .module, importedCount, totalCount))
                            .monospacedDigit()
                        progressBar
                    }
                    progressCard
                }
            } buttons: {
                if isComplete {
                    OnboardingV3ActionButtons(primaryTitle: #localized("Continue", bundle: .module),
                                              onPrimary: onContinue)
                }
            }
            .animation(.default, value: isComplete)
            .task(simulateImport)
    }
}

private extension OnboardingV3ImportProgressView {
    func simulateImport() async {
        while importedCount < totalCount {
            do {
                try await Task.sleep(for: .milliseconds(20))
            } catch {
                return
            }
            importedCount = min(totalCount, importedCount + 3)
        }
    }

    func importedCount(for category: Category) -> Int {
        let previousTotal = categories.prefix { $0.type != category.type }.reduce(0) { $0 + $1.total }
        return min(category.total, max(0, importedCount - previousTotal))
    }

    var progressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.black.opacity(0.48))
                Capsule()
                    .fill(PassColor.signalSuccess)
                    .frame(width: proxy.size.width * CGFloat(importedCount) / CGFloat(max(totalCount, 1)))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    var progressCard: some View {
        VStack(alignment: .leading, spacing: 24) {
            OnboardingV3SectionHeader(title: #localized("Progress", bundle: .module))
            ForEach(categories, id: \.type) { category in
                row(for: category)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PassColor.backgroundStrong, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    func row(for category: Category) -> some View {
        let imported = importedCount(for: category)
        return HStack(spacing: 16) {
            SquircleThumbnail(data: .icon(category.type.regularIcon),
                              tintColor: category.type.normMajor2Color,
                              backgroundColor: category.type.normMinor1Color,
                              height: 40)
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: category.title)
                Text("\(imported) of \(category.total) imported", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(PassColor.textWeak)
                    .monospacedDigit()
            }
            Spacer()
            if imported >= category.total {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(PassColor.signalSuccess)
            } else {
                ProgressView()
            }
        }
        .accessibilityElement(children: .combine)
    }
}
