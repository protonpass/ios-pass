//
// MapLoginItem.swift
// Proton Pass - Created on 03/08/2023.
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
import CryptoKit
import Entities

/// A login item can have multiple associated URLs while the OS expects a single URL per item,
/// so we need to make a separate entry for each URL in the credential database.
/// This use case map a login item into multiple `CredentialIdentity`
public protocol MapLoginItemUseCase: Sendable {
    func execute(item: SymmetricallyEncryptedItem,
                 symmetricKey: SymmetricKey,
                 includePasskeys: Bool,
                 includeOneTimeCodes: Bool) throws -> [CredentialIdentity]
}

public extension MapLoginItemUseCase {
    func callAsFunction(item: SymmetricallyEncryptedItem,
                        symmetricKey: SymmetricKey,
                        includePasskeys: Bool,
                        includeOneTimeCodes: Bool) throws -> [CredentialIdentity] {
        try execute(item: item,
                    symmetricKey: symmetricKey,
                    includePasskeys: includePasskeys,
                    includeOneTimeCodes: includeOneTimeCodes)
    }
}

public final class MapLoginItem: Sendable, MapLoginItemUseCase {
    public init() {}

    public func execute(item: SymmetricallyEncryptedItem,
                        symmetricKey: SymmetricKey,
                        includePasskeys: Bool,
                        includeOneTimeCodes: Bool) throws -> [CredentialIdentity] {
        let itemContent = try item.getItemContent(symmetricKey: symmetricKey)
        guard let data = itemContent.loginItem else {
            throw PassError.credentialProvider(.notLogInItem)
        }
        let lastUseTime = itemContent.item.lastUseTime ?? 0

        // Decompose into password identities
        var passwords = [CredentialIdentity]()
        if !data.authIdentifier.isEmpty, !data.password.isEmpty {
            passwords = data.autofillableUrls.map {
                CredentialIdentity.password(.init(shareId: itemContent.shareId,
                                                  itemId: itemContent.item.itemID,
                                                  username: data.authIdentifier,
                                                  url: $0,
                                                  lastUseTime: lastUseTime))
            }
        }

        // Decompose into one-time code identities
        var oneTimeCodes = [CredentialIdentity]()
        if includeOneTimeCodes, !data.authIdentifier.isEmpty, !data.totpUri.isEmpty {
            oneTimeCodes = data.autofillableUrls.map {
                CredentialIdentity.oneTimeCode(.init(shareId: itemContent.shareId,
                                                     itemId: itemContent.itemId,
                                                     username: data.authIdentifier,
                                                     url: $0,
                                                     lastUseTime: lastUseTime))
            }
        }

        // Decompose into passkeys identities
        let passkeys = includePasskeys ? data.passkeys.map {
            CredentialIdentity.passkey(.init(shareId: itemContent.shareId,
                                             itemId: itemContent.itemId,
                                             relyingPartyIdentifier: $0.rpID,
                                             userName: $0.userName,
                                             userHandle: $0.userHandle,
                                             credentialId: $0.credentialID))
        } : []

        return passwords + oneTimeCodes + passkeys
    }
}
