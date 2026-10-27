//
// BaseItemDetailViewModel.swift
// Proton Pass - Created on 08/09/2022.
// Copyright (c) 2022 Proton Technologies AG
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
import Combine
import Core
import DIComposition
import Entities
import FactoryKit
import Macro
import Screens
import Stores
import SwiftUI

@MainActor
protocol ItemDetailViewModelDelegate: AnyObject {
    func itemDetailViewModelWantsToGoBack(isShownAsSheet: Bool)
    func itemDetailViewModelWantsToEditItem(_ itemContent: ItemContent)
    func itemDetailViewModelWantsToShowFullScreen(_ data: FullScreenData)
}

// swiftlint:disable type_body_length
@MainActor
class BaseItemDetailViewModel: ObservableObject {
    @Published private(set) var isFreeUser = false
    @Published private(set) var isMonitored = false // Only applicable to login items
    @Published private(set) var files: FetchableObject<[ItemFile]> = .fetching
    @Published var filePreviewMode: FileAttachmentPreviewMode?
    @Published var urlToSave: URL?
    @Published var urlToShare: URL?
    @Published var moreInfoSectionExpanded = false
    @Published var showingTrashAliasAlert = false
    @Published var showingLeaveShareAlert = false
    @Published var deleteShareItemAlert = false
    @Published var showingVaultMoveAlert = false

    @Published private(set) var passkeysAllowed = true

    private var superBindValuesCalled = false
    private var publicLinkAllowed = true
    private var itemSharingAllowed = true

    var fileUiModels: [FileAttachmentUiModel] {
        guard case let .fetched(files) = files else {
            return []
        }
        var uiModels = [FileAttachmentUiModel]()
        for file in files {
            let formattedSize = formatFileAttachmentSize(file.size)
            if let name = file.name,
               let mimeType = file.mimeType {
                let fileGroup = getFileGroup(mimeType: mimeType)
                uiModels.append(.init(id: file.fileID,
                                      persistentFileUID: file.persistentFileUID,
                                      url: nil,
                                      state: .uploaded,
                                      name: name,
                                      group: fileGroup,
                                      formattedSize: formattedSize))
            } else {
                assertionFailure("Missing file name and MIME type")
            }
        }
        return uiModels
    }

    let isShownAsSheet: Bool

    let upgradeChecker: any UpgradeCheckerProtocol
    private(set) var itemContent: ItemContent {
        didSet {
            customFields = itemContent.customFields
        }
    }

    /// A `@Published` copy of `itemContent` because
    /// we need to pass it as `Binding` to `PermenentlyDeleteItemModifier`
    @Published var itemToBeDeleted: (any ItemTypeIdentifiable)?

    private(set) var customFields: [CustomField]
    let vault: VaultListUiModel?
    let shareContent: ShareContent?
    let logger = dependency(\ToolingContainer.logger)

    private let appContentManager = dependency(\ServiceContainer.appContentManager)
    private let canUserPerformActionOnVault = dependency(\UseCasesContainer.canUserPerformActionOnVault)
    private let pinItems = dependency(\UseCasesContainer.pinItems)
    private let unpinItems = dependency(\UseCasesContainer.unpinItems)
    private let toggleItemMonitoring = dependency(\UseCasesContainer.toggleItemMonitoring)
    private let addItemReadEvent = dependency(\UseCasesContainer.addItemReadEvent)
    private let organizationRepository = dependency(\RepositoryContainer.organizationRepository)
    private let arePasskeysAllowed = dependency(\UseCasesContainer.arePasskeysAllowed)
    @LazyInjected(\RepositoryContainer.itemRepository) private(set) var itemRepository
    @LazyInjected(\RouterContainer.mainUIKitSwiftUIRouter) private(set) var router
    @LazyInjected(\UIComponentsContainer.itemContextMenuHandler) var itemContextMenuHandler
    @LazyInjected(\ServiceContainer.syncEventLoop) var syncEventLoop
    @LazyInjected(\UseCasesContainer.leaveShare) var leaveShareUsecase
    @LazyInjected(\ServiceContainer.userManager) var userManager
    @LazyInjected(\RepositoryContainer.fileAttachmentRepository) private var fileRepository
    @LazyInjected(\UseCasesContainer.formatFileAttachmentSize) private var formatFileAttachmentSize
    @LazyInjected(\UseCasesContainer.getFileGroup) private var getFileGroup
    @LazyInjected(\UseCasesContainer.generateFileTempUrl) private var generateFileTempUrl
    @LazyInjected(\UseCasesContainer.downloadAndDecryptFile) private var downloadAndDecryptFile
    @LazyInjected(\ToolingContainer.preferencesManager) var preferencesManager
    @LazyInjected(\UseCasesContainer.getFeatureFlagStatus)
    var getFeatureFlagStatus

    var folderSupported: Bool {
        getFeatureFlagStatus(for: FeatureFlagType.passFolder)
    }

    var isPerCheckExclusionEnabled: Bool {
        getFeatureFlagStatus(for: FeatureFlagType.passMonitorPerCheckExclusion)
    }

    var offersIncludeInMonitoring: Bool {
        !isMonitored
    }

    var flagsToToggleFullMonitoring: [ItemFlag] {
        [.skipHealthCheck(isMonitored)]
    }

    var isAllowedToEdit: Bool {
        guard let vault else {
            return false
        }
        return canUserPerformActionOnVault(for: vault.vault)
    }

    var isAllowedToClone: Bool {
        guard itemIsLinkToVault, isAllowedToEdit else { return false }
        switch itemContent.type {
        case .alias:
            return false

        case .creditCard, .custom, .sshKey, .wifi:
            return !isFreeUser

        default:
            return true
        }
    }

    var showFileAttachmentsSection: Bool {
        itemContent.item.hasFiles && (!files.isFetched || files.fetchedObject?.isEmpty == false)
    }

    var canShareItem: Bool {
        vault?.vault.shareRole != .read && !itemContent.isAlias && (publicLinkAllowed || itemSharingAllowed)
    }

    var canViewItemHistory: Bool {
        vault?.vault.shareRole != .read
    }

    var numberOfSharedMembers: Int {
        var members = itemContent.item.shareCount

        if let vault = vault?.vault, vault.shared {
            members += vault.members
        }

        return members
    }

    var itemIsLinkToVault: Bool {
        vault?.vault.isVaultRepresentation ?? false
    }

    var sharedItem: Bool {
        vault?.vault.shareType == .item
    }

    weak var delegate: (any ItemDetailViewModelDelegate)?
    var cancellables = Set<AnyCancellable>()

    var path: [FolderUiModel] {
        guard let shareContent, let folderId = itemContent.item.folderID else {
            return []
        }
        return shareContent.getPathOfElement(containerId: folderId)
    }

    init(isShownAsSheet: Bool,
         itemContent: ItemContent,
         upgradeChecker: any UpgradeCheckerProtocol) {
        self.isShownAsSheet = isShownAsSheet
        self.itemContent = itemContent
        customFields = itemContent.customFields
        self.upgradeChecker = upgradeChecker
        shareContent = appContentManager.getShareContent(for: itemContent.shareId)
        vault = shareContent?.toVaultListUiModel

        bindValues()
        checkIfFreeUser()
        setup()
        addItemReadEvent(itemContent)

        if itemContent.type == .login {
            let userId = itemContent.userId
            organizationRepository.passkeyPolicyChanges
                .filter { $0 == userId }
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in
                    guard let self else { return }
                    loadPasskeyPolicy()
                }
                .store(in: &cancellables)
        }

        assert(superBindValuesCalled, "bindValues must be overridden with call to super")
    }

    /// To be overidden with super call by subclasses
    func bindValues() {
        isMonitored = !itemContent.item.monitoringDisabled
        superBindValuesCalled = true
    }

    func copyToClipboard(text: String, message: String) {
        donateToItemForceTouchTip()
        router.action(.copyToClipboard(text: text, message: message))
    }

    func copyTOTPToken(_ token: String) {
        copyToClipboard(text: token, message: #localized("TOTP copied"))
    }

    func copyHiddenText(_ text: String) {
        copyToClipboard(text: text, message: #localized("Hidden text copied"))
    }

    func goBack() {
        delegate?.itemDetailViewModelWantsToGoBack(isShownAsSheet: isShownAsSheet)
    }

    func edit() {
        donateToItemForceTouchTip()
        delegate?.itemDetailViewModelWantsToEditItem(itemContent)
    }

    func share() {
        guard let vault, vault.vault.shareRole != .read else { return }
        router.present(for: .shareVaultFromItemDetail(vault, itemContent))
    }

    func fetchAttachments() async {
        guard itemContent.item.hasFiles, let share = vault?.vault else { return }
        do {
            if files.isError {
                files = .fetching
            }
            let userId = try await userManager.getActiveUserId()
            let files = try await fileRepository.getActiveItemFiles(userId: userId,
                                                                    item: itemContent,
                                                                    share: share)
            self.files = .fetched(files)
        } catch {
            files = .error(error)
            logger.error(error)
        }
    }

    /// `onItemNotFound` is triggered when item is already deleted but the app tries to refresh
    func refresh(onItemNotFound: (() -> Void)? = nil) {
        Task { [weak self] in
            guard let self else { return }
            do {
                let shareId = itemContent.shareId
                let itemId = itemContent.item.itemID
                guard let updatedItemContent =
                    try await itemRepository.getItemContent(shareId: shareId,
                                                            itemId: itemId) else {
                    onItemNotFound?()
                    return
                }
                itemContent = updatedItemContent
                bindValues()
                await fetchAttachments()
            } catch {
                logger.error(error)
                router.display(element: .displayErrorBanner(error))
            }
        }
    }

    func showLarge(_ data: FullScreenData) {
        delegate?.itemDetailViewModelWantsToShowFullScreen(data)
    }

    func moveToAnotherVault() {
        router.present(for: .moveItemsBetweenVaults(.singleItem(itemContent)))
    }

    func toggleItemPinning() {
        Task { [weak self] in
            guard let self else {
                return
            }
            defer { router.display(element: .globalLoading(shouldShow: false)) }
            do {
                logger.trace("beginning of pin/unpin of \(itemContent.debugDescription)")
                router.display(element: .globalLoading(shouldShow: true))
                if itemContent.item.pinned {
                    try await unpinItems([itemContent])
                } else {
                    try await pinItems([itemContent])
                }
                let message = itemContent.item.pinned ?
                    #localized("Item successfully unpinned") : #localized("Item successfully pinned")
                router.display(element: .successMessage(message, config: .refresh))
                logger.trace("Success of pin/unpin of \(itemContent.debugDescription)")
                donateToItemForceTouchTip()
            } catch {
                handle(error)
            }
        }
    }

    func toggleFullItemMonitoring() {
        toggleMonitoring(weakness: .fullyExcluded)
    }

    func toggleMonitoring(weakness: ItemWeaknessDisplay) {
        Task { [weak self] in
            guard let self else {
                return
            }
            defer { router.display(element: .globalLoading(shouldShow: false)) }
            do {
                let including = offersIncludeInMonitoring
                let flags = if case .fullyExcluded = weakness {
                    flagsToToggleFullMonitoring
                } else {
                    [weakness.flag(isMonitored)]
                }
                logger.trace("Updating monitoring flags \(flags) for \(itemContent.debugDescription)")
                router.display(element: .globalLoading(shouldShow: true))
                try await toggleItemMonitoring(item: itemContent, flags: flags)
                logger.trace("Updated monitoring flags \(flags) for \(itemContent.debugDescription)")
                switch weakness {
                case .fullyExcluded:
                    if including {
                        router.display(element: .successMessage(#localized("Item included for monitoring")))
                    } else {
                        router.display(element: .infosMessage(#localized("Item excluded from monitoring")))
                    }

                case let .weakness(kind, isExcluded):
                    if isExcluded {
                        router.display(element: .successMessage(kind.alertRestoredMessage))
                    } else {
                        router.display(element: .infosMessage(kind.alertIgnoredMessage))
                    }
                }
                refresh()
            } catch {
                handle(error)
            }
        }
    }

    func copyNoteContent() {
        guard itemContent.type == .note else {
            assertionFailure("Only applicable to note item")
            return
        }
        copyToClipboard(text: itemContent.note, message: #localized("Note content copied"))
    }

    func clone() {
        router.present(for: .cloneItem(itemContent))
    }

    func moveToTrash() {
        itemContextMenuHandler.trash(itemContent)
    }

    func restore() {
        itemContextMenuHandler.restore(itemContent)
    }

    /// Overridden by alias detail page
    func disableAlias() {}

    func permanentlyDelete() {
        itemContextMenuHandler.deletePermanently(itemContent)
    }

    func upgrade() {
        router.present(for: .upgradeFlow)
    }

    func showItemHistory() {
        if canViewItemHistory {
            router.present(for: .history(itemContent))
        }
    }

    func handle(_ error: any Error,
                file: String = #file,
                function: String = #function,
                line: UInt = #line,
                column: UInt = #column) {
        logger.error(error, file: file, function: function, line: line, column: column)
        router.display(element: .displayErrorBanner(error))
    }

    func leaveShare() {
        guard let share = vault?.vault else {
            return
        }
        Task { [weak self] in
            guard let self else {
                return
            }
            defer { router.display(element: .globalLoading(shouldShow: false)) }
            do {
                router.display(element: .globalLoading(shouldShow: true))
                let userId = try await userManager.getActiveUserId()
                try await leaveShareUsecase(userId: userId, with: share.shareId)
                syncEventLoop.forceSync()
                router.action(.screenDismissal(.all))
            } catch {
                handle(error)
            }
        }
    }
}

// MARK: - Private APIs

private extension BaseItemDetailViewModel {
    func checkIfFreeUser() {
        Task { [weak self] in
            guard let self else { return }
            do {
                isFreeUser = try await upgradeChecker.isFreeUser()
            } catch {
                handle(error)
            }
        }
    }

    func donateToItemForceTouchTip() {
        Task {
            await ItemForceTouchTip.didPerformEligibleQuickAction.donate()
        }
    }

    func setup() {
        Task { [weak self] in
            guard let self else { return }
            do {
                let organization = try await organizationRepository.getOrganization(userId: itemContent.userId)
                if let settings = organization?.settings {
                    itemSharingAllowed = settings.itemShareMode == .enabled
                    publicLinkAllowed = settings.publicLinkMode == .enabled
                }
            } catch {
                handle(error)
            }
            // After the fetch above, so a missing organization is refreshed once rather than twice
            if itemContent.type == .login {
                passkeysAllowed = await arePasskeysAllowed(userId: itemContent.userId)
            }
        }
    }

    func loadPasskeyPolicy() {
        Task { [weak self] in
            guard let self else { return }
            passkeysAllowed = await arePasskeysAllowed(userId: itemContent.userId)
        }
    }
}

extension BaseItemDetailViewModel: FileAttachmentsViewHandler {
    var fileAttachmentsSectionPrimaryColor: Color {
        itemContent.type.normMajor2Color
    }

    var itemContentType: ItemContentType {
        itemContent.type
    }

    func retryFetchingAttachments() {
        Task { [weak self] in
            guard let self else { return }
            await fetchAttachments()
        }
    }

    func open(_ file: FileAttachmentUiModel) {
        openPreview(file, postAction: .none)
    }

    func save(_ file: FileAttachmentUiModel) {
        openPreview(file, postAction: .save)
    }

    func share(_ file: FileAttachmentUiModel) {
        openPreview(file, postAction: .share)
    }
}

private extension BaseItemDetailViewModel {
    func openPreview(_ file: FileAttachmentUiModel,
                     postAction: FileAttachmentPreviewPostDownloadAction) {
        Task {
            do {
                guard case let .fetched(files) = files else {
                    throw PassError.fileAttachment(.failedToDownloadNoFetchedFiles)
                }
                guard let file = files.first(where: { $0.fileID == file.id }) else {
                    throw PassError.fileAttachment(.missingFile(file.id))
                }

                let userId = try await userManager.getActiveUserId()
                let url = try generateFileTempUrl(userId: userId,
                                                  item: itemContent,
                                                  file: file)
                if FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
                    switch postAction {
                    case .save:
                        urlToSave = url

                    case .share:
                        urlToShare = url

                    case .none:
                        filePreviewMode = .item(file, self, postAction)
                    }
                } else {
                    // The preview page downloads the file
                    filePreviewMode = .item(file, self, postAction)
                }
            } catch {
                handle(error)
            }
        }
    }
}

extension BaseItemDetailViewModel: FileAttachmentPreviewHandler {
    func downloadAndDecrypt(file: ItemFile) async throws
        -> AsyncThrowingStream<ProgressEvent<URL>, any Error> {
        let userId = try await userManager.getActiveUserId()
        return try await downloadAndDecryptFile(userId: userId,
                                                item: itemContent,
                                                file: file)
    }
}

// swiftlint:enable type_body_length
