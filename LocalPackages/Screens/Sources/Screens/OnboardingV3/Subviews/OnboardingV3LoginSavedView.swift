//
// OnboardingV3LoginSavedView.swift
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

struct OnboardingV3LoginSavedView: View {
    let logins: [OnboardingV3SavedLogin]
    let canAddAnother: Bool
    let onContinue: () -> Void
    let onAddAnother: () -> Void

    var body: some View {
        OnboardingV3Page(title: #localized("Login saved", bundle: .module),
                         // swiftlint:disable:next line_length
                         subtitle: #localized("Your vault is no longer empty. Add the few sites you sign in to every day - that is when AutoFill starts saving you time.",
                                              bundle: .module)) {
            VStack(alignment: .leading, spacing: 16) {
                OnboardingV3SectionHeader(title: #localized("%1$lld of %2$lld everyday logins",
                                                            bundle: .module,
                                                            logins.count,
                                                            OnboardingV3ViewModel.everydayLoginGoal))
                ForEach(logins, id: \.self, content: row)
            }
        } buttons: {
            OnboardingV3ActionButtons(primaryTitle: #localized("Continue", bundle: .module),
                                      onPrimary: onContinue,
                                      secondaryTitle: canAddAnother ? #localized("Add another", bundle: .module) :
                                          nil,
                                      onSecondary: onAddAnother)
        }
    }
}

private extension OnboardingV3LoginSavedView {
    func row(for login: OnboardingV3SavedLogin) -> some View {
        HStack(spacing: 16) {
            SquircleThumbnail(data: .initials(String(login.title.prefix(2)).uppercased()),
                              tintColor: ItemContentType.login.normMajor2Color,
                              backgroundColor: ItemContentType.login.normMinor1Color,
                              height: 40)
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: login.title)
                Text(verbatim: login.username)
                    .font(.subheadline)
                    .foregroundStyle(PassColor.textWeak)
            }
            .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }
}
