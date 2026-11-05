//
// ItemsTabView.swift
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

import Client
import Core
import DesignSystem
import Entities
import Macro
import ProtonCoreUIFoundations
import Screens
import Stores
import SwiftUI
import TipKit

private let kFloatingCreateButtonSize: CGFloat = 60
private let kFloatingCreateButtonBottomPadding: CGFloat = 16

struct ItemsTabView: View {
    // swiftlint:disable:next private_swiftui_state
    @StateObject var viewModel: ItemsTabViewModel
    @State private var safeAreaInsets = EdgeInsets.zero
    @Namespace private var animationNamespace
    @State private var aliasToTrash: (any ItemTypeIdentifiable)?

    @AppStorage(Constants.QA.useSwiftUIList, store: kSharedUserDefaults)
    private var useSwiftUIList = false

    var body: some View {
        ZStack {
            switch viewModel.sectionedItems {
            case .fetching:
                if let inlineSyncProgress {
                    FullSyncProgressView(viewModel: inlineSyncProgress)
                } else {
                    ItemsTabsSkeleton()
                }

            case let .fetched(sections):
                if let inlineSyncProgress {
                    FullSyncProgressView(viewModel: inlineSyncProgress)
                } else {
                    vaultContent(sections)
                }

                itemForceTouchTip
                Spacer()

            case let .error(error):
                RetryableErrorView(error: error, onRetry: viewModel.refresh)
            }
        }
        .animation(.default, value: viewModel.sectionedItems)
        .animation(.default, value: viewModel.shouldShowSyncProgress)
        .background(PassColor.backgroundNorm)
        .navigationBarHidden(true)
        .onChange(of: viewModel.filterOption) {
            viewModel.filterAndSortItems()
        }
        .onChange(of: viewModel.selectedSortType) {
            viewModel.filterAndSortItems()
        }
        .alert("Moving items", isPresented: $viewModel.showSharedItemsAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Move") {
                viewModel.presentVaultListToMoveSelectedItems()
            }
        } message: {
            // swiftlint:disable:next line_length
            Text("At least one of the selected items is currently shared. Moving it to another vault will remove access for all other users.")
        }
    }

    private var inlineSyncProgress: FullSyncProgressViewModel? {
        viewModel.shouldShowSyncProgress ? viewModel.inlineSyncProgress : nil
    }

    private func vaultContent(_ sections: [SectionedItemUiModel]) -> some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                ItemsTabTopBar(animationNamespace: animationNamespace,
                               isEditMode: $viewModel.isEditMode,
                               showPromoBadge: viewModel.showPromoBadge) { action in
                    viewModel.handleTopbarAction(action)
                }
                .hidden(!viewModel.vaultCreationAllowed && viewModel.noVaults && viewModel.isEmpty)

                if viewModel.showingUpgradeAppBanner {
                    Button(action: { viewModel.openAppOnAppStore() },
                           label: {
                               // swiftlint:disable:next line_length
                               TextBanner(#localized("Your current version of the app is no longer supported. Please update to the latest version."))
                                   .padding()
                           })
                }

                if !viewModel.showingUpgradeAppBanner,
                   !viewModel.banners.isEmpty,
                   !viewModel.isEditMode {
                    InfoBannerViewStack(banners: viewModel.banners,
                                        dismiss: { _ in },
                                        action: { viewModel.handleAction(banner: $0) })
                        .padding()
                }

                if let pinnedItems = viewModel.pinnedItems,
                   !pinnedItems.isEmpty,
                   !viewModel.isEditMode,
                   viewModel.appContentManager.shareSelection != .trash {
                    PinnedItemsView(pinnedItems: pinnedItems,
                                    onSearch: { viewModel.searchPinnedItems() },
                                    action: { viewModel.viewDetail(of: $0) })
                    Divider()
                }

                if sections.isEmpty {
                    emptySections
                } else {
                    itemList(sections)
                    Spacer()
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .edgesIgnoringSafeArea(.bottom)
            .animation(.default, value: viewModel.appContentManager.state)
            .animation(.default, value: viewModel.appContentManager.filterOption)
            .animation(.default, value: viewModel.banners.count)
            .animation(.default, value: viewModel.pinnedItems)
            .animation(.default, value: viewModel.isEditMode)
            .animation(.default, value: viewModel.showingUpgradeAppBanner)
            .task {
                await viewModel.loadPinnedItems()
            }
            .onFirstAppear {
                safeAreaInsets = proxy.safeAreaInsets
            }
            .modifier(AliasTrashAlertModifier(showingTrashAliasAlert: $aliasToTrash.mappedToBool(),
                                              enabled: aliasToTrash?.aliasEnabled ?? false,
                                              disableAction: {
                                                  if let aliasToTrash {
                                                      viewModel.itemContextMenuHandler
                                                          .disableAlias(aliasToTrash)
                                                  }
                                              },
                                              trashAction: {
                                                  if let aliasToTrash {
                                                      viewModel.itemContextMenuHandler.trash(aliasToTrash)
                                                  }
                                              }))
            .modifier(PermenentlyDeleteItemModifier(item: $viewModel.itemToBePermanentlyDeleted,
                                                    onDisableAlias: { viewModel.disableAlias() },
                                                    onDelete: { viewModel.permanentlyDelete() }))
        }
        .animation(.default, value: viewModel.isEditMode)
        .overlay(alignment: .bottomTrailing) {
            if #available(iOS 26.0, *), showFloatingCreateButton {
                floatingCreateButton
            }
        }
        .searchScreen(searchMode: $viewModel.searchMode,
                      animationNamespace: animationNamespace)
    }
}

private extension ItemsTabView {
    var showFloatingCreateButton: Bool {
        viewModel.canCreateItem && !viewModel.isEditMode
    }

    var floatingCreateButtonClearance: CGFloat {
        if #available(iOS 26.0, *), showFloatingCreateButton {
            kFloatingCreateButtonSize + kFloatingCreateButtonBottomPadding
        } else {
            0
        }
    }

    @available(iOS 26.0, *)
    var floatingCreateButton: some View {
        Button(action: viewModel.createNewItem) {
            ZStack {
                IconProvider.plus
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: kFloatingCreateButtonSize, height: kFloatingCreateButtonSize)
        .tint(PassColor.interactionNorm)
        .buttonStyle(.glassProminent)
        .accessibilityLabel(HomepageTab.itemCreation.hint)
        .padding(.bottom, kFloatingCreateButtonBottomPadding)
        .padding(.trailing, 22)
    }

    @ViewBuilder
    var emptySections: some View {
        switch viewModel.appContentManager.shareSelection {
        case .all:
            if viewModel.noVaults {
                NoVaultsView(canCreate: viewModel.vaultCreationAllowed,
                             onCreate: viewModel.createVault)
                    .padding(.bottom, safeAreaInsets.bottom)
            } else {
                emptyVaultView(canCreateItems: viewModel.canCreateItem)
            }

        case .precise:
            emptyVaultView(canCreateItems: viewModel.canCreateItem)

        case .trash:
            EmptyTrashView()
                .padding(.bottom, safeAreaInsets.bottom)

        case .sharedByMe, .sharedWithMe:
            VStack {
                Spacer()
                Text(viewModel.appContentManager
                    .shareSelection == .sharedByMe ? "You have not shared any items" :
                    "No items are shared with you")
                    .font(.title2)
                    .fontWeight(.bold)
                    .padding(.vertical)
                    .foregroundStyle(PassColor.textNorm)
                Spacer()
            }
            .padding(.horizontal)
            .padding(.bottom, safeAreaInsets.bottom)
        }
    }

    func emptyVaultView(canCreateItems: Bool) -> some View {
        EmptyVaultView(isFolderSelected: viewModel.appContentManager.shareSelection.isFolderSelection,
                       canCreateAliases: viewModel.aliasesAllowed,
                       canCreateItems: canCreateItems,
                       onCreate: { viewModel.createNewItem(type: $0) })
            .task {
                await viewModel.applyAliasLimitation()
            }
    }

    @ViewBuilder
    func itemList(_ sections: [SectionedItemUiModel]) -> some View {
        if useSwiftUIList {
            ScrollViewReader { proxy in
                ItemListView(safeAreaInsets: safeAreaInsets,
                             bottomInset: floatingCreateButtonClearance,
                             content: {
                                 ForEach(sections) { section in
                                     Section(content: {
                                         ForEach(section.items) { item in
                                             itemRow(item)
                                         }
                                     }, header: {
                                         Text(section.sectionTitle)
                                             .font(.callout)
                                             .foregroundStyle(PassColor.textWeak)
                                             .frame(maxWidth: .infinity, alignment: .leading)
                                     })
                                     .id(section.id)
                                 }
                             },
                             onRefresh: viewModel.forceSyncIfNotEditMode)
                    .if(viewModel.selectedSortType.isAlphabetical) { view in
                        view.overlay {
                            HStack {
                                Spacer()
                                SectionIndexTitles(proxy: proxy,
                                                   direction: viewModel.selectedSortType.sortDirection)
                            }
                        }
                    }
            }
        } else {
            let sections: [TableView<ItemUiModel, ItemRow, Text>.Section] = sections.map { section in
                .init(type: section.id,
                      title: section.sectionTitle,
                      items: section.items)
            }
            TableView(sections: sections,
                      configuration: .init(showSectionIndexTitles: viewModel.selectedSortType
                          .isAlphabetical,
                          rowSpacing: 8,
                          bottomInset: floatingCreateButtonClearance),
                      // Force reload rows when bulk selecting or when the 2FA badge visibility changes
                      id: viewModel.currentSelectedItems.value.hashValue &+ (viewModel.totpAllowed ? 0 : 1),
                      itemView: { itemRow($0) },
                      headerView: { _ in nil },
                      onRefresh: viewModel.forceSyncIfNotEditMode)
        }
    }

    @ViewBuilder
    func itemRow(_ item: ItemUiModel) -> ItemRow {
        let isTrashed = item.state == .trashed
        let isSwipeEnabled = !viewModel.appContentManager.shareSelection.isShared
        let isEditable = viewModel.isEditable(item)
        let isSelected = viewModel.isSelected(item)
        ItemRow(item: item,
                showTotpBadge: item.hasTotpUri && viewModel.totpAllowed,
                isEditMode: viewModel.isEditMode,
                isEditable: isEditable,
                isPasswordHidden: viewModel.isPasswordHidden(item),
                isSelected: isSelected,
                isTrashed: isTrashed,
                isSwipeEnabled: isSwipeEnabled,
                onSelectThumbnail: { viewModel.handleThumbnailSelection(item) },
                onSelectItem: { viewModel.handleSelection(item) },
                itemToBePermanentlyDeleted: $viewModel.itemToBePermanentlyDeleted,
                onAliasTrash: { aliasToTrash = item },
                itemContextMenuHandler: viewModel.itemContextMenuHandler)
    }
}

private struct ItemRow: View {
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes
    let item: ItemUiModel
    let showTotpBadge: Bool
    let isEditMode: Bool
    let isEditable: Bool
    let isPasswordHidden: Bool
    let isSelected: Bool
    let isTrashed: Bool
    let isSwipeEnabled: Bool
    let onSelectThumbnail: () -> Void
    let onSelectItem: () -> Void
    let itemToBePermanentlyDeleted: Binding<(any ItemTypeIdentifiable)?>
    let onAliasTrash: () -> Void
    let itemContextMenuHandler: ItemContextMenuHandler

    var body: some View {
        Button(action: onSelectItem) {
            GeneralItemRow(thumbnailView: {
                               if isEditMode, isSelected {
                                   SquircleCheckbox()
                               } else {
                                   ItemSquircleThumbnail(data: item.thumbnailData(),
                                                         isEnabled: item.isAlias ? item.isAliasEnabled : true,
                                                         pinned: item.pinned)
                                       .onTapGesture(perform: onSelectThumbnail)
                               }
                           },
                           title: item.title,
                           description: item.description,
                           spellOutDescription: [.login, .alias].contains(item.type),
                           showTotpBadge: showTotpBadge,
                           isShared: item.shared)
                .if(!isEditMode) { view in
                    view.itemContextMenu(item: item,
                                         isTrashed: isTrashed,
                                         isEditable: isEditable,
                                         canBeTrashed: isSwipeEnabled,
                                         isPasswordHidden: isPasswordHidden,
                                         onPermanentlyDelete: {
                                             itemToBePermanentlyDeleted.wrappedValue = item
                                         },
                                         onAliasTrash: onAliasTrash,
                                         handler: itemContextMenuHandler)
                }
                .background(isSelected ? PassColor.interactionNormMinor1 : .clear)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .animation(.default, value: isSelected)
        }
        .if(isSwipeEnabled) { view in
            view.modifier(ItemSwipeModifier(itemToBePermanentlyDeleted: itemToBePermanentlyDeleted,
                                            item: item,
                                            isEditMode: isEditMode,
                                            isTrashed: isTrashed,
                                            isEditable: isEditable,
                                            itemContextMenuHandler: itemContextMenuHandler))
        }
        .disabled(!isEditable && isEditMode)
        .listRowSeparator(.hidden)
        .listRowInsets(.init(top: 4, leading: 0, bottom: 4, trailing: 0))
        .listRowBackground(Color.clear)
        .padding(.horizontal, showButtonShapes ? -16 : 0)
    }
}

private struct ItemsTabsSkeleton: View {
    var body: some View {
        VStack {
            HStack {
                SkeletonBlock()
                    .frame(width: DesignConstant.searchBarHeight)
                    .clipShape(Circle())

                SkeletonBlock()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .frame(height: DesignConstant.searchBarHeight)
            .shimmering()

            HStack {
                SkeletonBlock()
                    .frame(width: 60)
                    .clipShape(Capsule())

                Spacer()

                SkeletonBlock()
                    .frame(width: 150)
                    .clipShape(Capsule())
            }
            .frame(height: 18)
            .frame(maxWidth: .infinity)
            .shimmering()

            HStack {
                SkeletonBlock()
                    .frame(width: 100, height: 18)
                    .clipShape(Capsule())
                Spacer()
            }
            .shimmering()

            ScrollView {
                LazyVStack(spacing: 20) {
                    ForEach(0..<20, id: \.self) { _ in
                        itemRow
                    }
                }
            }
            .disabled(true)
        }
        .padding(.horizontal)
    }

    private var itemRow: some View {
        HStack(spacing: 16) {
            SkeletonBlock()
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading) {
                Spacer()
                SkeletonBlock()
                    .frame(width: 170, height: 10)
                    .clipShape(Capsule())
                Spacer()
                SkeletonBlock()
                    .frame(width: 200, height: 10)
                    .clipShape(Capsule())
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .shimmering()
    }
}

private extension ItemsTabView {
    var itemForceTouchTip: some View {
        VStack {
            Spacer()
            TipView(ItemForceTouchTip())
                .passTipView()
                .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ItemListView<Content: View>: View {
    let safeAreaInsets: EdgeInsets
    let bottomInset: CGFloat
    let showScrollIndicators: Bool
    let content: () -> Content
    let onRefresh: @Sendable () async -> Void

    init(safeAreaInsets: EdgeInsets,
         bottomInset: CGFloat = 0,
         showScrollIndicators: Bool = true,
         @ViewBuilder content: @escaping () -> Content,
         onRefresh: @Sendable @escaping () async -> Void) {
        self.safeAreaInsets = safeAreaInsets
        self.bottomInset = bottomInset
        self.showScrollIndicators = showScrollIndicators
        self.content = content
        self.onRefresh = onRefresh
    }

    var body: some View {
        List {
            content()
        }
        .listStyle(.plain)
        .contentMargins(.bottom, safeAreaInsets.bottom + bottomInset, for: .scrollContent)
        .scrollIndicatorsHidden(!showScrollIndicators)
        .refreshable(action: onRefresh)
    }
}
