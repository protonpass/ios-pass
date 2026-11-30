//
// IndexAllLoginItemsTests.swift
// Proton Pass - Created on 08/09/2026.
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

@testable import UseCases
import Client
import ClientMocks
import Combine
import CoreMocks
import CryptoKit
import Entities
import EntitiesMocks
import Foundation
import ProtonCoreLogin
import Testing
import UseCasesMocks

@Suite(.tags(.useCase))
struct IndexAllLoginItemsTests {
    private let userId: String
    private let credentialManager: CredentialManagerProtocolMock
    private let arePasskeysAllowed: ArePasskeysAllowedUseCaseMock
    private let isTotpAllowed: IsTotpAllowedUseCaseMock
    private let sut: any IndexAllLoginItemsUseCase

    init() throws {
        let userData = UserData.random()
        userId = userData.user.ID

        let symmetricKey = SymmetricKey(size: .bits256)
        let symmetricKeyProvider = SymmetricKeyProviderMock()
        symmetricKeyProvider.stubbedGetSymmetricKeyResult = symmetricKey

        let userManager = UserManagerProtocolMock()
        userManager.stubbedAllUserAccounts = .init([userData])

        let share = Share.random(canAutoFill: true, flags: 0)
        let shareRepository = ShareRepositoryProtocolMock()
        shareRepository.stubbedGetSharesResult = [.init(encryptedContent: nil, share: share)]

        let itemRepository = ItemRepositoryProtocolMock()
        itemRepository.stubbedGetActiveLogInItemsResult = try [
            makeEncryptedItem(shareId: share.shareID,
                              data: .login(.mock(urls: ["https://example.com"], passkeys: [.sample])),
                              key: symmetricKey)
        ]

        credentialManager = CredentialManagerProtocolMock()
        arePasskeysAllowed = ArePasskeysAllowedUseCaseMock()
        isTotpAllowed = IsTotpAllowedUseCaseMock()

        sut = IndexAllLoginItems(userManager: userManager,
                                 itemRepository: itemRepository,
                                 shareRepository: shareRepository,
                                 credentialManager: credentialManager,
                                 mapLoginItem: MapLoginItem(),
                                 arePasskeysAllowed: arePasskeysAllowed,
                                 isTotpAllowed: isTotpAllowed,
                                 symmetricKeyProvider: symmetricKeyProvider,
                                 logManager: LogManagerProtocolMock())
    }
}

extension IndexAllLoginItemsTests {
    @Test func `Index passkeys when the organization allows them`() async throws {
        arePasskeysAllowed.allowedByUserId[userId] = true

        try await sut()

        #expect(credentialManager.inserted.contains { $0.passkey != nil })
    }

    @Test func `Skip passkeys when the organization disables them`() async throws {
        arePasskeysAllowed.allowedByUserId[userId] = false

        try await sut()

        #expect(!credentialManager.inserted.contains { $0.passkey != nil })
        #expect(credentialManager.inserted.contains { $0.password != nil })
    }

    @Test func `Index one-time codes when the organization allows TOTP`() async throws {
        isTotpAllowed.allowedByUserId[userId] = true

        try await sut()

        #expect(credentialManager.inserted.contains { $0.oneTimeCode != nil })
    }

    @Test func `Skip one-time codes when the organization disables TOTP`() async throws {
        isTotpAllowed.allowedByUserId[userId] = false

        try await sut()

        #expect(!credentialManager.inserted.contains { $0.oneTimeCode != nil })
        #expect(credentialManager.inserted.contains { $0.password != nil })
        #expect(credentialManager.inserted.contains { $0.passkey != nil })
    }
}
