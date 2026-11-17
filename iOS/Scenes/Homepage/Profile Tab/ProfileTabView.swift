//
// ProfileTabView.swift
// Proton Pass - Created on 07/03/2023.
// Copyright (c) 2023 Proton Technologies AG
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

import Core
import DesignSystem
import Entities
import Macro
import ProtonCoreLogin
import ProtonCoreUIFoundations
import Screens
import SwiftUI

// swiftlint:disable:next type_body_length
struct ProfileTabView: View {
    // swiftlint:disable:next private_swiftui_state
    @StateObject var viewModel: ProfileTabViewModel
    @Namespace private var animationNamespace
    @State private var sheet: Sheet?
    @State private var bugReportSent = false
    @State private var showSwitcher = false
    @State private var showImportOptions = false

    private enum Sheet: Identifiable {
        case feedbackChannels
        case bugReport
        case importFromChrome
        case qaFeatures

        var id: Self {
            self
        }
    }

    var body: some View {
        mainContainer
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.large)
            .background(PassColor.backgroundNorm)
            .toolbar { toolbarContent }
            .if(viewModel.activeAccountDetail) { view, activeAccount in
                view
                    .modifier(AccountSwitchModifier(details: viewModel.accountDetails,
                                                    activeId: activeAccount.id,
                                                    showSwitcher: $showSwitcher,
                                                    animationNamespace: animationNamespace,
                                                    onSelect: { viewModel.switch(to: $0) },
                                                    onManage: { viewModel.manageAccount($0) },
                                                    onSignOut: { viewModel.signOut(account: $0) },
                                                    onAddAccount: { viewModel.addAccount() }))
            }
            .navigationStackEmbeded()
            .confirmationDialog("Import to Proton Pass",
                                isPresented: $showImportOptions) {
                if viewModel.isChromeInstalled {
                    Button(role: nil,
                           action: { sheet = .importFromChrome },
                           label: { Text("Import from Chrome") })
                }

                Button(role: nil,
                       action: { viewModel.showImportInstructions() },
                       label: { Text("Import from other sources") })

                Button(role: .cancel, label: { Text("Cancel") })
            }
            .sheet(item: $sheet, onDismiss: showReportSuccessMessageIfNeeded) { sheet in
                switch sheet {
                case .feedbackChannels:
                    FeedbackChannelsView { selectedChannel in
                        switch selectedChannel {
                        case .bugReport:
                            self.sheet = .bugReport

                        default:
                            self.sheet = nil
                            if let urlString = selectedChannel.urlString {
                                viewModel.open(urlString: urlString)
                            }
                        }
                    }

                case .bugReport:
                    BugReportView(onSuccess: {
                        bugReportSent = true
                        self.sheet = nil
                    })

                case .importFromChrome:
                    ImportFromChromeInstructions()

                case .qaFeatures:
                    QAFeaturesView()
                }
            }
            .task {
                await viewModel.reload()
            }
    }

    /// A banner shown while the bug report sheet is still on screen is attached to it and leaves with it
    private func showReportSuccessMessageIfNeeded() {
        guard bugReportSent else { return }
        bugReportSent = false
        viewModel.showReportSuccessMessage()
    }

    var mainContainer: some View {
        ScrollView {
            VStack {
                accountSection.accessibilityIdentifierBranch("AccountSection")

                itemCountSection.accessibilityIdentifierBranch("ItemSection")

                securitySection
                    .padding(.bottom)

                if viewModel.autoFillEnabled {
                    autoFillEnabledSection
                } else {
                    autoFillDisabledSection
                }

                passwordHistorySection
                    .padding(.top)

                if viewModel.aliasesAllowed {
                    aliasesSection
                        .padding(.top)
                }

                secureLinkSection
                    .padding(.top)

                settingsSection
                    .padding(.top)

                importSection
                    .padding(.vertical)

                aboutSection

                helpCenterSection
                    .padding(.vertical)

                Text("Version \(Bundle.main.displayedAppVersion)")
                    .sectionTitleText()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .onTapGesture(count: 3) {
                        if Bundle.main.isQaBuild {
                            sheet = .qaFeatures
                        }
                    }
                Spacer()
            }
            .padding(.top)
            .animation(.default, value: viewModel.showAutomaticCopyTotpCodeExplanation)
            .animation(.default, value: viewModel.localAuthenticationMethod)
            .animation(.default, value: viewModel.accountDetails)
        }.accessibilityIdentifierBranch("ProfileTabView")
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            if viewModel.plan?.shouldUpsell == true {
                CapsuleLabelButton(icon: PassIcon.diamond,
                                   title: #localized("Upgrade"),
                                   titleColor: PassColor.interactionNorm,
                                   backgroundColor: PassColor.interactionNormMinor2,
                                   action: { viewModel.upgrade() })
            }
        }
    }

    @ViewBuilder
    private var accountSection: some View {
        if let activeUser = viewModel.activeAccountDetail {
            VStack {
                Text("Account")
                    .profileSectionTitle()
                    .accessibilityIdentifierLeaf("Text")

                VStack(spacing: 0) {
                    Group {
                        if showSwitcher {
                            AccountCell(detail: AccountCellDetail.empty,
                                        animationNamespace: animationNamespace)
                        } else {
                            AccountCell(detail: activeUser,
                                        animationNamespace: animationNamespace)
                                .animation(.default, value: showSwitcher)
                                .onTapGesture {
                                    withAnimation {
                                        showSwitcher.toggle()
                                    }
                                }
                        }
                    }
                    .padding()
                    .accessibilityIdentifierLeaf("AccountCell")

                    if viewModel.isEasyDeviceMigrationEnabled {
                        PassDivider()
                        signInToAnotherDeviceSection
                    }
                }.roundedEditableSection()
            }.padding()
        }
    }

    private var itemCountSection: some View {
        VStack(spacing: 0) {
            if let storage = viewModel.storageUiModel {
                HStack {
                    Text("Storage")
                        .profileSectionTitle(maxWidth: nil)
                    Spacer()
                    StorageCounter(used: storage.used,
                                   total: storage.total,
                                   shouldUpsell: viewModel.plan?.manageSubscription == true,
                                   onUpgrade: viewModel.webUpgrade)
                }
                .padding(.horizontal)
            } else {
                Text("Items")
                    .profileSectionTitle()
                    .padding(.horizontal)
            }
            ItemCountView(plan: viewModel.plan,
                          onSelectItemType: { viewModel.handleItemTypeSelection($0) },
                          onSelectLoginsWith2fa: { viewModel.showLoginsWith2fa() })
        }
    }

    private var securitySection: some View {
        VStack(spacing: 0) {
            Text("Security")
                .profileSectionTitle()
                .padding(.bottom, DesignConstant.sectionPadding)

            VStack(spacing: 0) {
                OptionRow(action: { viewModel.editLocalAuthenticationMethod() },
                          height: .tall,
                          content: {
                              VStack(alignment: .leading, spacing: DesignConstant.sectionPadding / 2) {
                                  Text("Unlock with")
                                      .sectionTitleText()

                                  Text(viewModel.localAuthenticationMethod.title)
                                      .foregroundStyle(PassColor.textNorm)
                              }
                          },
                          trailing: { ChevronRight() })

                if viewModel.localAuthenticationMethod != .none {
                    PassDivider()

                    OptionRow(action: { viewModel.editAppLockTime() },
                              height: .tall,
                              content: {
                                  VStack(alignment: .leading, spacing: DesignConstant.sectionPadding / 2) {
                                      Text("Automatic lock")
                                          .sectionTitleText()

                                      Text(viewModel.appLockTime.description)
                                          .foregroundStyle(PassColor.textNorm)
                                  }
                              },
                              trailing: {
                                  if viewModel.canUpdateAppLockTime {
                                      ChevronRight()
                                  }
                              })
                              .disabled(!viewModel.canUpdateAppLockTime)
                }

                switch viewModel.localAuthenticationMethod {
                case .none:
                    EmptyView()

                case let .biometric(type):
                    PassDivider()

                    OptionRow(height: .tall) {
                        if let message = type.fallbackToPasscodeMessage {
                            StaticToggle(message,
                                         isOn: viewModel.fallbackToPasscode,
                                         action: { viewModel.toggleFallbackToPasscode() })
                        }
                    }

                case .pin:
                    PassDivider()

                    OptionRow(action: { viewModel.editPINCode() },
                              height: .medium,
                              content: {
                                  HStack {
                                      Text("Change PIN code")
                                      Spacer()
                                      CircleButton(icon: IconProvider.grid3,
                                                   iconColor: PassColor.interactionNormMajor2,
                                                   backgroundColor: PassColor.interactionNormMinor1,
                                                   action: nil)
                                  }
                                  .foregroundStyle(PassColor.interactionNormMajor2)
                              })
                }
            }
            .roundedEditableSection()
        }
        .padding(.horizontal)
    }

    private var autoFillDisabledSection: some View {
        VStack(spacing: 0) {
            OptionRow(height: .medium) {
                HStack {
                    Text("AutoFill disabled")
                        .foregroundStyle(PassColor.textNorm)

                    Spacer()

                    Button { viewModel.handleEnableAutoFillAction() } label: {
                        if #available(iOS 18, *) {
                            Text("Enable")
                        } else {
                            Label(ProcessInfo.processInfo.isiOSAppOnMac ? "Show me how" : "Open Settings",
                                  systemImage: "arrow.up.right.square")
                        }
                    }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(PassColor.interactionNormMajor2)
                }
            }
            .roundedEditableSection()

            Text("AutoFill on apps and websites by enabling Proton Pass AutoFill")
                .sectionTitleText()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, DesignConstant.sectionPadding / 2)
        }
        .padding(.horizontal)
    }

    private var autoFillEnabledSection: some View {
        VStack {
            VStack(spacing: 0) {
                OptionRow(height: .medium) {
                    StaticToggle(#localized("QuickType bar suggestions"),
                                 isOn: viewModel.quickTypeBar,
                                 action: { viewModel.toggleQuickTypeBar() })
                }

                if viewModel.totpAllowed {
                    PassSectionDivider()

                    OptionRow(height: .medium) {
                        StaticToggle(#localized("Copy 2FA code"),
                                     isOn: viewModel.automaticallyCopyTotpCode,
                                     action: { viewModel.toggleAutomaticCopyTotpCode() })
                    }
                }
            }
            .roundedEditableSection()

            if viewModel.totpAllowed, viewModel.showAutomaticCopyTotpCodeExplanation {
                Text("Automatic copy of the 2FA code requires biometric lock or PIN code to be set up")
                    .sectionTitleText()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private var secureLinkSection: some View {
        let canCreatePublicLink = viewModel.plan?.publicLinkCreationAllowed
        VStack(spacing: 0) {
            OptionRow(action: {
                          if canCreatePublicLink == false {
                              viewModel.upsell()
                          } else {
                              viewModel.showSecureLinkList()
                          }
                      },
                      height: .tall,
                      content: {
                          HStack(spacing: DesignConstant.sectionPadding / 2) {
                              Text("Secure link")
                                  .foregroundStyle(PassColor.textNorm)

                              Spacer()

                              if canCreatePublicLink == true, let secureLinks = viewModel.secureLinks {
                                  CapsuleCounter(count: secureLinks.count,
                                                 foregroundStyle: PassColor.textNorm,
                                                 background: PassColor.backgroundMedium)
                              }
                          }
                      },
                      trailing: {
                          if canCreatePublicLink == false {
                              PassIcon.passSubscriptionBadge
                                  .resizable()
                                  .scaledToFit()
                                  .frame(height: 24)
                          } else {
                              ChevronRight()
                          }
                      })
        }
        .roundedEditableSection()
        .padding(.horizontal)
    }

    private var settingsSection: some View {
        TextOptionRow(title: #localized("Settings"), action: { viewModel.showSettingsMenu() })
            .frame(height: 75)
            .roundedEditableSection()
            .padding(.horizontal)
    }

    private var importSection: some View {
        VStack(spacing: 0) {
            TextOptionRow(title: #localized("Import to Proton Pass"),
                          action: {
                              if viewModel.isChromeInstalled {
                                  showImportOptions.toggle()
                              } else {
                                  viewModel.showImportInstructions()
                              }
                          })

            if #available(iOS 26.0, *) {
                PassSectionDivider()

                TextOptionRow(title: #localized("Export data to another app"),
                              action: { viewModel.beginExportFlow() })
            }
        }
        .roundedEditableSection()
        .padding(.horizontal)
    }

    private var aboutSection: some View {
        VStack(spacing: 0) {
            TextOptionRow(title: #localized("Privacy policy"), action: { viewModel.showPrivacyPolicy() })
            PassSectionDivider()
            TextOptionRow(title: #localized("Terms of service"), action: { viewModel.showTermsOfService() })
        }
        .roundedEditableSection()
        .padding(.horizontal)
    }

    private var passwordHistorySection: some View {
        TextOptionRow(title: #localized("Generated passwords"), action: { viewModel.showPasswordHistory() })
            .frame(height: 75)
            .roundedEditableSection()
            .padding(.horizontal)
    }

    private var aliasesSection: some View {
        TextOptionRow(title: #localized("Alias management"), action: { viewModel.showAliasSyncConfiguration() })
            .frame(height: 75)
            .roundedEditableSection()
            .padding(.horizontal)
    }

    private var helpCenterSection: some View {
        VStack(spacing: 0) {
            Text("Help center")
                .profileSectionTitle()
                .padding(.bottom, DesignConstant.sectionPadding)

            VStack(spacing: 0) {
                TextOptionRow(title: #localized("Feedback"), action: { sheet = .feedbackChannels })

                PassSectionDivider()
                OptionRow(action: { viewModel.showTutorial() },
                          content: {
                              Text("How to use Proton Pass")
                                  .foregroundStyle(PassColor.textNorm)
                          },
                          trailing: {
                              IconProvider.arrowOutSquare
                                  .resizable()
                                  .scaledToFit()
                                  .frame(height: 16)
                                  .foregroundStyle(PassColor.textHint)
                          })
            }
            .roundedEditableSection()
        }
        .padding(.horizontal)
    }

    private var signInToAnotherDeviceSection: some View {
        OptionRow(action: { viewModel.showSignInToAnotherDevice() },
                  content: {
                      Text(#localized("Sign in to another device"))
                          .foregroundStyle(PassColor.textNorm)
                          .frame(maxWidth: .infinity, alignment: .leading)
                  },
                  leading: {
                      IconProvider.qrCode
                          .resizable()
                          .scaledToFit()
                          .frame(width: 24, height: 24)
                          .padding(6)
                          .padding(.trailing)
                  },
                  trailing: { ChevronRight() })
            .frame(height: 75)
    }
}

private extension View {
    func profileSectionTitle(maxWidth: CGFloat? = .infinity) -> some View {
        foregroundStyle(PassColor.textNorm)
            .font(.callout.weight(.bold))
            .frame(maxWidth: maxWidth, alignment: .leading)
    }
}

struct SentinelSheetView: View {
    @Binding var isPresented: Bool
    let sentinelActive: Bool
    let mainAction: () -> Void
    let secondaryAction: () -> Void
    private let isIpad = UIDevice.current.isIpad

    var body: some View {
        ZStack(alignment: .topTrailing) {
            background

            mainSentinelSheet

            Button { isPresented = false } label: {
                Image(systemName: "xmark.circle.fill")
                    .resizable()
                    .padding(4)
                    .frame(width: 30, height: 30)
                    .foregroundStyle(.black.opacity(0.7))
            }
            .buttonStyle(.plain)
            .padding()
        }
        .preferredColorScheme(.light)
        .fittedPresentationDetent(onHeightChanged: nil)
    }

    private var mainSentinelSheet: some View {
        VStack(spacing: DesignConstant.sectionPadding) {
            if isIpad {
                Spacer()
            }
            PassIcon.netShield
                .resizable()
                .scaledToFit()
            if isIpad {
                Spacer()
            }
            VStack(spacing: 8) {
                Text("Proton Sentinel")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(PassColor.textInvert)

                Text("Sentinel description")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(PassColor.textInvert)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.bottom, 8)
            }
            VStack(spacing: 8) {
                CapsuleTextButton(title: sentinelActive ? #localized("Disable Proton Sentinel") :
                    #localized("Enable Proton Sentinel"),
                    titleColor: PassColor.interactionNormMinor1,
                    backgroundColor: PassColor.interactionNormMajor2,
                    height: 48,
                    action: mainAction)
                    .padding(.horizontal, DesignConstant.sectionPadding)

                CapsuleTextButton(title: #localized("Learn more"),
                                  titleColor: PassColor.interactionNormMajor2,
                                  backgroundColor: PassColor.interactionNormMinor1,
                                  height: 48,
                                  action: secondaryAction)
                    .padding(.horizontal, DesignConstant.sectionPadding)
            }
            if isIpad {
                Spacer()
            }
        }
        .padding()
    }

    @ViewBuilder
    private var background: some View {
        Color.white
            .ignoresSafeArea()
        LinearGradient(colors: [
            .clear,
            Color(red: 112 / 255, green: 76 / 255, blue: 225 / 255, opacity: 0.15)
        ],
        startPoint: .top,
        endPoint: .bottom)
            .ignoresSafeArea()
    }
}
