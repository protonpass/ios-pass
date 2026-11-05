//
// IsPasswordHiddenTests.swift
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

import ClientMocks
import Entities
import EntitiesMocks
import Testing
import UseCases

@MainActor
@Suite(.tags(.useCase))
struct IsPasswordHiddenTests {
    let appContentManager = AppContentManagerProtocolMock()
    let shareRepository = ShareRepositoryProtocolMock()
    let restricted = Share.random(shareRoleID: ShareRole.read.rawValue, flags: 2)
    let unrestricted = Share.random(shareRoleID: ShareRole.read.rawValue, flags: 0)

    var sut: IsPasswordHidden {
        IsPasswordHidden(appContentManager: appContentManager, shareRepository: shareRepository)
    }

    @Test func `a loaded restricted share hides the password`() async {
        appContentManager.stubbedGetShareContentResult = ShareContent(share: restricted, elements: [])
        shareRepository.stubbedGetShareResult = unrestricted

        #expect(await sut(shareId: restricted.shareId))
    }

    @Test func `a loaded unrestricted share shows the password even if storage still restricts it`() async {
        appContentManager.stubbedGetShareContentResult = ShareContent(share: unrestricted, elements: [])
        shareRepository.stubbedGetShareResult = restricted

        #expect(await sut(shareId: unrestricted.shareId) == false)
    }

    @Test func `a share missing from memory is read from local storage`() async {
        shareRepository.stubbedGetShareResult = restricted

        #expect(await sut(shareId: restricted.shareId))
        let readShareId = await shareRepository.invokedGetShareParameters?.shareId
        #expect(readShareId == restricted.shareId)
    }

    @Test func `an unrestricted local share shows the password`() async {
        shareRepository.stubbedGetShareResult = unrestricted

        #expect(await sut(shareId: unrestricted.shareId) == false)
    }

    @Test func `a share found nowhere hides the password`() async {
        #expect(await sut(shareId: "unknown"))
    }

    @Test func `a failing local read hides the password`() async {
        await shareRepository.failGetShare(with: PassError.unexpectedError)

        #expect(await sut(shareId: unrestricted.shareId))
    }
}

private extension ShareRepositoryProtocolMock {
    func failGetShare(with error: any Error) {
        getShareShareIdThrowableError2 = error
    }
}
