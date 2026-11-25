//
// OnboardingPaymentStep.swift
// Proton Pass - Created on 28/03/2025.
// Copyright (c) 2025 Proton Technologies AG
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
//

import DesignSystem
import DIComposition
import FactoryKit
import Macro
import ProtonCorePaymentsV2
import SwiftUI
import UseCases

struct OnboardingPaymentStep: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @State private var selection: Selection = .plus
    @State private var showNoPlansAlert = false
    let plans: PassPlans
    @Binding var selectedPlan: PlanUiModel?
    let onPurchase: () -> Void
    private let makePassDashboardUrl = dependency(\UseCasesContainer.makePassDashboardUrl)

    private enum Selection {
        case plus, unlimited

        var ctaTitle: String {
            switch self {
            case .plus:
                #localized("Get Pass Plus", bundle: .module)

            case .unlimited:
                #localized("Get Proton Unlimited", bundle: .module)
            }
        }
    }

    var body: some View {
        if plans.noPlansAvailable {
            Color.clear
                .onAppear {
                    showNoPlansAlert.toggle()
                }
                .alert("Upgrade unavailable on mobile",
                       isPresented: $showNoPlansAlert,
                       actions: {
                           Button(action: {
                               if let url = URL(string: makePassDashboardUrl(comparing: nil)) {
                                   openURL(url)
                               }
                               dismiss()
                           }, label: {
                               Text("Open web dashboard", bundle: .module)
                           })

                           Button(action: dismiss.callAsFunction,
                                  label: { Text("Cancel", bundle: .module) })
                       },
                       message: {
                           Text("Please use our web account dashboard instead",
                                bundle: .module)
                       })
        } else {
            plansDetail
        }
    }
}

private extension OnboardingPaymentStep {
    var plansDetail: some View {
        VStack {
            Spacer()
                .frame(maxHeight: 52)

            Text("Unlock premium features.", bundle: .module)
                .font(.title3)
                .fontWeight(.bold)
                .themedForegroundStyle(dark: .white, light: PassColor.textNorm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, DesignConstant.onboardingPadding)

            planSelector
                .padding(.horizontal, DesignConstant.onboardingPadding)
                .animation(.default, value: selection)

            ScrollView(showsIndicators: false) {
                switch selection {
                case .plus:
                    OnboardingPassPlusView(foldersEnabled: plans.foldersEnabled)

                case .unlimited:
                    OnboardingProtonUnlimitedView()
                }
            }
            .padding(.horizontal, DesignConstant.onboardingPadding)

            ctaButton
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            selection = plans.plus != nil ? .plus : .unlimited
            selectedPlan = plans.plus ?? plans.unlimited
        }
    }

    var planSelector: some View {
        HStack {
            if let plusPlan = plans.plus {
                planDetail(name: "Plus",
                           plan: plusPlan,
                           selected: selection == .plus,
                           onSelect: {
                               selection = .plus
                               selectedPlan = plans.plus
                           })
            }

            if let unlimitedPlan = plans.unlimited {
                planDetail(name: "Unlimited",
                           plan: unlimitedPlan,
                           selected: selection == .unlimited,
                           onSelect: {
                               selection = .unlimited
                               selectedPlan = plans.unlimited
                           })
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(GeometryReader { proxy in
            if plans.onePlanAvailable {
                whiteCapsule
            } else {
                HStack {
                    if selection == .unlimited {
                        Spacer()
                    }

                    if #available(iOS 26.0, *) {
                        whiteCapsule
                            .frame(maxWidth: proxy.size.width / 2)
                            .glassEffect(in: .capsule)
                    } else {
                        whiteCapsule
                            .frame(maxWidth: proxy.size.width / 2)
                    }

                    if selection == .plus {
                        Spacer()
                    }
                }
            }
        })
        .padding(4)
        .background(ThemedColor(dark: Color.black,
                                light: Color.white).opacity(0.3).clipShape(.capsule))
    }

    var whiteCapsule: some View {
        Color.white
            .clipShape(.capsule)
    }

    func planDetail(name: String,
                    plan: PlanUiModel,
                    selected: Bool,
                    onSelect: @escaping () -> Void) -> some View {
        VStack(alignment: .center) {
            Text(verbatim: name)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .center)
            Text(verbatim: plan.displayMonthlyPrice)
                .font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .foregroundStyle(selected ? PassColor.textInvert : colorScheme == .dark ? .white : PassColor
            .textNorm)
        .contentShape(.rect)
        .onTapGesture(perform: onSelect)
    }

    var ctaButton: some View {
        VStack(alignment: .center, spacing: 0) {
            CapsuleTextButton(title: selection.ctaTitle,
                              titleColor: colorScheme == .dark ? PassColor.textInvert : PassColor
                                  .interactionNormMinor2,
                              font: .body,
                              fontWeight: .medium,
                              backgroundColor: colorScheme == .dark ? .white : .black,
                              height: 52,
                              action: onPurchase)
                .padding(DesignConstant.onboardingPadding)

            if let selectedPlan {
                Text("Auto renews at \(selectedPlan.displayYearlyPrice) every year",
                     bundle: .module)
                    .font(.callout)
                    .themedForegroundStyle(dark: .white, light: PassColor.textNorm)
                    .padding([.bottom, .horizontal], DesignConstant.onboardingPadding)
            }
        }
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: -4)
        .overlay(alignment: .top) {
            Rectangle()
                .inset(by: 0.5)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                .frame(height: 1)
        }
    }
}
