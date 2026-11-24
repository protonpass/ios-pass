//
// FolderSupportStateTests.swift
// Proton Pass - Created on 17/09/2026.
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

@testable import Entities
import EntitiesMocks
import Testing

@Suite(.tags(.entity))
struct FolderSupportStateTests {
    @Test(arguments: [true, false])
    func `folders are unsupported while the flag is off, whatever the plan allows`(folderAllowed: Bool) {
        let sut = FolderSupportState(flagEnabled: false,
                                     plan: .mock(type: "plus", folderAllowed: folderAllowed))

        #expect(!sut.isSupported)
        #expect(!sut.canCreateAndModifyFolders)
        #expect(!sut.shouldUpsell)
    }

    @Test func `a not yet loaded plan grants nothing`() {
        let sut = FolderSupportState(flagEnabled: true, plan: nil)

        #expect(!sut.isSupported)
        #expect(!sut.canCreateAndModifyFolders)
        #expect(!sut.shouldUpsell)
    }

    @Test(arguments: [
        ("plus", true, true, false, true, false),
        ("free", false, false, false, false, true),
        ("free", false, true, false, false, false),
        ("plus", false, true, false, false, false),
        ("business", false, true, true, false, true)
    ])
    func `plan drives support once the flag is on`(type: String,
                                                   folderAllowed: Bool,
                                                   hideUpgrade: Bool,
                                                   b2bUpsell: Bool,
                                                   canCreateAndModifyFolders: Bool,
                                                   shouldUpsell: Bool) {
        let sut = FolderSupportState(flagEnabled: true,
                                     plan: .mock(type: type,
                                                 hideUpgrade: hideUpgrade,
                                                 folderAllowed: folderAllowed,
                                                 b2bUpsell: b2bUpsell))

        #expect(sut.isSupported)
        #expect(sut.canCreateAndModifyFolders == canCreateAndModifyFolders)
        #expect(sut.shouldUpsell == shouldUpsell)
    }

    @Test func `folder creation upsell is offered whatever the folder limits`() {
        let sut = FolderSupportState(flagEnabled: true, plan: .mock(type: "free", folderAllowed: false))
        let content = ShareContent(share: .random(shareRoleID: ShareRole.manager.rawValue), elements: [])

        #expect(sut.canOfferFolderCreation(in: content, limits: .zero))
    }

    @Test func `folder creation is never offered in read only vaults`() {
        let content = ShareContent(share: .random(shareRoleID: ShareRole.read.rawValue), elements: [])

        #expect(!FolderSupportState(flagEnabled: true, plan: .mock(type: "free", folderAllowed: false))
            .canOfferFolderCreation(in: content, limits: .unlimited))
        #expect(!FolderSupportState(flagEnabled: true, plan: .mock(folderAllowed: true))
            .canOfferFolderCreation(in: content, limits: .unlimited))
    }

    @Test func `allowed plans are offered folder creation only within limits`() {
        let sut = FolderSupportState(flagEnabled: true, plan: .mock(folderAllowed: true))
        let content = ShareContent(share: .random(shareRoleID: ShareRole.manager.rawValue), elements: [])

        #expect(sut.canOfferFolderCreation(in: content, limits: .unlimited))
        #expect(!sut.canOfferFolderCreation(in: content, limits: .zero))
    }

    @Test(arguments: [(true, true), (false, false)])
    func `plans hiding upgrades are offered nothing`(folderAllowed: Bool, offered: Bool) {
        let sut = FolderSupportState(flagEnabled: true, plan: .mock(hideUpgrade: true, folderAllowed: folderAllowed))
        let content = ShareContent(share: .random(shareRoleID: ShareRole.manager.rawValue), elements: [])

        #expect(sut.canOfferFolderCreation(in: content, limits: .unlimited) == offered)
    }
}

private extension FolderLimits {
    static var zero: Self { .init(maxFoldersPerVault: 0, maxFoldersPerLayer: 0, maxFolderDepth: 0) }
    static var unlimited: Self { .init(maxFoldersPerVault: 100, maxFoldersPerLayer: 100, maxFolderDepth: 10) }
}
