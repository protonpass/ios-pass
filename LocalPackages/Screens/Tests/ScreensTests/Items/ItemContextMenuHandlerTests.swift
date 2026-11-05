//
// ItemContextMenuHandlerTests.swift
// Proton Pass - Created on 05/11/2026.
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

@testable import Screens
import ClientMocks
import Combine
import DIComposition
import Entities
import EntitiesMocks
import FactoryTesting
import Testing
import UseCases

@MainActor
@Suite(.tags(.viewModel),
       .timeLimit(.minutes(1)),
       .toolingContainer,
       .repositoryContainer,
       .useCasesContainer,
       .routerContainer)
struct ItemContextMenuHandlerTests {
    @Test(arguments: [(true, false), (false, true)])
    func `copying a password from the item menu does nothing under a restricted share`(hidden: Bool,
                                                                                       copies: Bool) async {
        let login = setUp(passwordHidden: hidden)
        let router = RouterContainer.shared.mainUIKitSwiftUIRouter()
        var copied = false
        let subscription = router.actionDestination.sink { _ in copied = true }
        let sut = ItemContextMenuHandler()

        sut.copyPassword(login)
        await sut.actionTask?.value

        #expect(copied == copies)
        subscription.cancel()
    }

    @Test(arguments: [(true, false), (false, true)])
    func `item history does not open for a restricted login`(hidden: Bool, opens: Bool) async {
        let login = setUp(passwordHidden: hidden)
        let router = RouterContainer.shared.mainUIKitSwiftUIRouter()
        var opened = false
        let subscription = router.newSheetDestination.sink { _ in opened = true }
        let sut = ItemContextMenuHandler()

        sut.viewHistory(login)
        await sut.actionTask?.value

        #expect(opened == opens)
        subscription.cancel()
    }

    @Test func `a password copy superseded during a slow share lookup copies nothing`() async {
        let login = setUp(passwordHidden: false)
        let lookup = GatedIsPasswordHidden()
        UseCasesContainer.shared.isPasswordHidden.register { lookup }
        let router = RouterContainer.shared.mainUIKitSwiftUIRouter()
        var copiedTexts: [String] = []
        let subscription = router.actionDestination.sink { action in
            if case let .copyToClipboard(text, _) = action {
                copiedTexts.append(text)
            }
        }
        let sut = ItemContextMenuHandler()

        sut.copyPassword(login)
        let superseded = sut.actionTask
        while !lookup.isWaiting {
            await Task.yield()
        }
        sut.copyItemUsername(login)
        await sut.actionTask?.value
        lookup.open()
        await superseded?.value

        #expect(copiedTexts == ["Mock User"])
        subscription.cancel()
    }

    @Test func `item history superseded during a slow share lookup does not open`() async {
        let login = setUp(passwordHidden: false)
        let lookup = GatedIsPasswordHidden()
        UseCasesContainer.shared.isPasswordHidden.register { lookup }
        let router = RouterContainer.shared.mainUIKitSwiftUIRouter()
        var opened = false
        var copiedTexts: [String] = []
        let sheets = router.newSheetDestination.sink { _ in opened = true }
        let actions = router.actionDestination.sink { action in
            if case let .copyToClipboard(text, _) = action {
                copiedTexts.append(text)
            }
        }
        let sut = ItemContextMenuHandler()

        sut.viewHistory(login)
        let superseded = sut.actionTask
        while !lookup.isWaiting {
            await Task.yield()
        }
        sut.copyItemUsername(login)
        await sut.actionTask?.value
        lookup.open()
        await superseded?.value

        #expect(!opened)
        #expect(copiedTexts == ["Mock User"])
        sheets.cancel()
        actions.cancel()
    }

    @Test func `item history still opens for a note under a restricted share`() async {
        let note = setUp(passwordHidden: true, contentData: .note)
        let router = RouterContainer.shared.mainUIKitSwiftUIRouter()
        var opened = false
        let subscription = router.newSheetDestination.sink { _ in opened = true }
        let sut = ItemContextMenuHandler()

        sut.viewHistory(note)
        await sut.actionTask?.value

        #expect(opened)
        subscription.cancel()
    }
}

private extension ItemContextMenuHandlerTests {
    func setUp(passwordHidden: Bool, contentData: ItemContentData = .login(.mock())) -> ItemContent {
        let item = ItemContent(shareId: "share",
                               itemUuid: "uuid",
                               userId: "user",
                               item: .random(),
                               name: "Proton",
                               note: "",
                               contentData: contentData,
                               customFields: [],
                               simpleLoginNote: nil)
        let itemRepository = ItemRepositoryProtocolMock()
        itemRepository.stubbedGetItemContentResult = item
        RepositoryContainer.shared.itemRepository.register { itemRepository }
        UseCasesContainer.shared.isPasswordHidden.register { IsPasswordHiddenStub(hidden: passwordHidden) }
        return item
    }
}

private struct IsPasswordHiddenStub: IsPasswordHiddenUseCase {
    let hidden: Bool

    func callAsFunction(shareId: String) async -> Bool {
        hidden && shareId == "share"
    }
}

private final class GatedIsPasswordHidden: IsPasswordHiddenUseCase {
    private var continuation: CheckedContinuation<Void, Never>?

    var isWaiting: Bool {
        continuation != nil
    }

    func callAsFunction(shareId: String) async -> Bool {
        await withCheckedContinuation { continuation = $0 }
        return false
    }

    func open() {
        continuation?.resume()
        continuation = nil
    }
}
