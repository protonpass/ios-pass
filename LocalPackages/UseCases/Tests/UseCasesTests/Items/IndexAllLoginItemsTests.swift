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

struct IndexAllLoginItemsTests {
    private let userId: String
    private let credentialManager: CredentialManagerProtocolMock
    private let getOrganizationSettings: GetOrganizationSettingsUseCaseMock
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

        var passkey = Passkey()
        passkey.keyID = "key-id"
        passkey.rpID = "example.com"
        passkey.userName = "john.doe"
        passkey.credentialID = Data("credential".utf8)
        passkey.userHandle = Data("handle".utf8)

        let protobuf = ItemContentProtobufFactory
            .createItemContentProtobuf(name: "Example",
                                       note: "",
                                       itemUuid: "uuid",
                                       data: .login(.mock(urls: ["https://example.com"],
                                                          passkeys: [passkey])),
                                       customFields: [])
        let itemRepository = ItemRepositoryProtocolMock()
        try itemRepository.stubbedGetActiveLogInItemsResult =
            [.random(shareId: share.shareID,
                     userId: userId,
                     encryptedContent: symmetricKey.encrypt(protobuf.data()).base64EncodedString(),
                     isLogInItem: true)]

        credentialManager = CredentialManagerProtocolMock()
        getOrganizationSettings = GetOrganizationSettingsUseCaseMock()

        sut = IndexAllLoginItems(userManager: userManager,
                                 itemRepository: itemRepository,
                                 shareRepository: shareRepository,
                                 localAccessDatasource: LocalAccessDatasourceProtocolMock(),
                                 credentialManager: credentialManager,
                                 mapLoginItem: MapLoginItem(),
                                 getOrganizationSettings: getOrganizationSettings,
                                 symmetricKeyProvider: symmetricKeyProvider,
                                 logManager: LogManagerProtocolMock())
    }

    private func isPasskey(_ credential: CredentialIdentity) -> Bool {
        if case .passkey = credential {
            true
        } else {
            false
        }
    }
}

extension IndexAllLoginItemsTests {
    @Test
    func `Index passkeys when the organization allows them`() async throws {
        getOrganizationSettings.settingsByUserId[userId] = .mock(canStorePasskey: .allowed)

        try await sut()

        #expect(credentialManager.inserted.contains(where: isPasskey))
    }

    @Test
    func `Skip passkeys when the organization disables them`() async throws {
        getOrganizationSettings.settingsByUserId[userId] = .mock(canStorePasskey: .disabled)

        try await sut()

        #expect(!credentialManager.inserted.contains(where: isPasskey))
        #expect(credentialManager.inserted.contains {
            if case .password = $0 {
                true
            } else {
                false
            }
        })
    }
}
