//
// IndexAllLoginItemsConcurrencyTests.swift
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

import Client
import ClientMocks
import CoreMocks
import CryptoKit
import Entities
import EntitiesMocks
import Foundation
import ProtonCoreLogin
import Testing
import UseCases
import UseCasesMocks

@Suite(.tags(.useCase))
struct IndexAllLoginItemsConcurrencyTests {
    @Test(.timeLimit(.minutes(1)))
    func `a run that read the old policy cannot re-index passkeys after the new policy applied`() async throws {
        let store = CredentialStoreFake()
        let gate = PolicyGate()
        let staleRun = try makeSut(store: store, policy: GatedPolicy(gate: gate))
        let freshRun = try makeSut(store: store, policy: FixedPolicy(allowed: false))

        let stale = Task { try await staleRun() }
        await gate.untilArrived()
        let fresh = Task { try await freshRun() }
        // Unserialized runs let `fresh` finish within this window and `stale` then re-adds the passkeys
        try await Task.sleep(for: .milliseconds(200))
        await gate.open()
        try await stale.value
        try await fresh.value

        #expect(!store.identities.contains { $0.isPasskey })
        #expect(store.identities.contains { $0.isPassword })
    }

    @Test func `overlapping runs do not duplicate identities`() async throws {
        let store = CredentialStoreFake()
        let gate = PolicyGate()
        let first = try makeSut(store: store, policy: GatedPolicy(gate: gate))
        let second = try makeSut(store: store, policy: FixedPolicy(allowed: true))

        let firstRun = Task { try await first() }
        await gate.untilArrived()
        let secondRun = Task { try await second() }
        try await Task.sleep(for: .milliseconds(200))
        await gate.open()
        try await firstRun.value
        try await secondRun.value

        #expect(store.identities.count { $0.isPasskey } == 1)
    }
}

private func makeSut(store: CredentialStoreFake,
                     policy: any ArePasskeysAllowedUseCase) throws -> IndexAllLoginItems {
    let key = SymmetricKey(size: .bits256)
    let symmetricKeyProvider = SymmetricKeyProviderMock()
    symmetricKeyProvider.stubbedGetSymmetricKeyResult = key

    let userManager = UserManagerProtocolMock()
    userManager.stubbedAllUserAccounts = .init([UserData.random()])

    let share = Share.random(canAutoFill: true, flags: 0)
    let shareRepository = ShareRepositoryProtocolMock()
    shareRepository.stubbedGetSharesResult = [.init(encryptedContent: nil, share: share)]

    let itemRepository = ItemRepositoryProtocolMock()
    itemRepository.stubbedGetActiveLogInItemsResult = try [
        makeEncryptedItem(shareId: share.shareID,
                          data: .login(.mock(urls: ["https://example.com"], passkeys: [.sample])),
                          key: key)
    ]

    return IndexAllLoginItems(userManager: userManager,
                              itemRepository: itemRepository,
                              shareRepository: shareRepository,
                              credentialManager: store,
                              mapLoginItem: MapLoginItem(),
                              arePasskeysAllowed: policy,
                              symmetricKeyProvider: symmetricKeyProvider,
                              logManager: LogManagerProtocolMock())
}

/// Models `ASCredentialIdentityStore` as a list: `removeAllCredentials` empties it, `insert` appends.
/// `@unchecked Sendable`: every access to `stored` goes through `lock`.
private final class CredentialStoreFake: CredentialManagerProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private var stored = [CredentialIdentity]()

    var identities: [CredentialIdentity] {
        lock.withLock { stored }
    }

    var isAutoFillEnabled: Bool {
        true
    }

    func remove(credentials: [CredentialIdentity]) async throws {}

    func insert(credentials: [CredentialIdentity]) async throws {
        lock.withLock { stored += credentials }
    }

    func removeAllCredentials() async throws {
        lock.withLock { stored.removeAll() }
    }

    @available(iOS 18, *)
    func enableAutoFill() async -> Bool {
        true
    }
}

/// Answers "allowed" (the policy before an organization refresh), once the test opens the gate
private struct GatedPolicy: ArePasskeysAllowedUseCase {
    let gate: PolicyGate

    func callAsFunction(userId: String) async -> Bool {
        await gate.pass()
        return true
    }
}

private struct FixedPolicy: ArePasskeysAllowedUseCase {
    let allowed: Bool

    func callAsFunction(userId: String) async -> Bool {
        allowed
    }
}

private actor PolicyGate {
    private var hasArrived = false
    private var arrival: CheckedContinuation<Void, Never>?
    private var waiter: CheckedContinuation<Void, Never>?

    func pass() async {
        hasArrived = true
        arrival?.resume()
        arrival = nil
        await withCheckedContinuation { waiter = $0 }
    }

    func untilArrived() async {
        if hasArrived {
            return
        }
        await withCheckedContinuation { arrival = $0 }
    }

    func open() {
        waiter?.resume()
        waiter = nil
    }
}

private extension CredentialIdentity {
    var isPasskey: Bool {
        if case .passkey = self {
            true
        } else {
            false
        }
    }

    var isPassword: Bool {
        if case .password = self {
            true
        } else {
            false
        }
    }
}
