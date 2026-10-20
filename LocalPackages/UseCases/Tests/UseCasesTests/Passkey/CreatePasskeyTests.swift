//
// CreatePasskeyTests.swift
// Proton Pass - Created on 20/10/2026.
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

import AuthenticationServices
import Entities
import Foundation
import PassRustCore
import Testing
import UIKit
import UseCases

@MainActor
@Suite(.tags(.useCase))
struct CreatePasskeyTests {
    private let arePasskeysAllowed = ArePasskeysAllowedUseCaseMock()
    private let managerProvider = PasskeyManagerProviderSpy()
    private let sut: CreatePasskey

    init() {
        sut = CreatePasskey(managerProvider: managerProvider, arePasskeysAllowed: arePasskeysAllowed)
    }

    @Test func `a passkey is not created when the organization disables passkeys`() async {
        arePasskeysAllowed.allowedByUserId["user-1"] = false

        await #expect(throws: PassError.credentialProvider(.passkeysDisabled)) {
            try await sut(.sample, userId: "user-1", bundle: .main, device: .current)
        }
        #expect(!managerProvider.wasUsed)
    }

    @Test func `the policy of the given user decides`() async {
        arePasskeysAllowed.allowedByUserId["user-2"] = false

        await #expect(throws: PasskeyManagerProviderSpy.Reached.self) {
            try await sut(.sample, userId: "user-1", bundle: .main, device: .current)
        }
        #expect(managerProvider.wasUsed)
    }
}

/// Stops `CreatePasskey` right after the policy gate, where it would start generating the passkey.
/// `@unchecked Sendable`: `wasUsed` is only written and read from the main actor-isolated tests.
private final class PasskeyManagerProviderSpy: PasskeyManagerProvider, @unchecked Sendable {
    struct Reached: Error {}

    private(set) var wasUsed = false

    var manager: any PasskeyManagerProtocol {
        get throws {
            wasUsed = true
            throw Reached()
        }
    }
}

private extension PasskeyCredentialRequest {
    static var sample: PasskeyCredentialRequest {
        .init(userName: "john.doe",
              relyingPartyIdentifier: "example.com",
              serviceIdentifier: .init(identifier: "example.com", type: .domain),
              recordIdentifier: nil,
              clientDataHash: Data("hash".utf8),
              userHandle: Data("handle".utf8),
              supportedAlgorithms: [],
              needsPrf: false,
              saltInput1: nil,
              saltInput2: nil,
              assertionPrf: nil)
    }
}
