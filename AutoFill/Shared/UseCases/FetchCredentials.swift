//
// FetchCredentials.swift
// Proton Pass - Created on 28/02/2024.
// Copyright (c) 2024 Proton Technologies AG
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
import Client
import Core
@preconcurrency import CryptoKit
import Entities
import Foundation
import UseCases

protocol FetchCredentialsUseCase: Sendable {
    @concurrent
    func callAsFunction(userId: String,
                        identifiers: [ASCredentialServiceIdentifier],
                        params: ASPasskeyCredentialRequestParameters?) async throws -> CredentialsFetchResult
}

struct FetchCredentials: FetchCredentialsUseCase {
    private let symmetricKeyProvider: any SymmetricKeyProvider
    private let accessRepository: any AccessRepositoryProtocol
    private let itemRepository: any ItemRepositoryProtocol
    private let shareRepository: any ShareRepositoryProtocol
    private let matchUrls: any MatchUrlsUseCase
    private let mapServiceIdentifierToURL: any MapASCredentialServiceIdentifierToURLUseCase
    private let arePasskeysAllowed: any ArePasskeysAllowedUseCase
    private let logger: Logger

    init(symmetricKeyProvider: any SymmetricKeyProvider,
         accessRepository: any AccessRepositoryProtocol,
         itemRepository: any ItemRepositoryProtocol,
         shareRepository: any ShareRepositoryProtocol,
         matchUrls: any MatchUrlsUseCase,
         mapServiceIdentifierToURL: any MapASCredentialServiceIdentifierToURLUseCase,
         arePasskeysAllowed: any ArePasskeysAllowedUseCase,
         logManager: any LogManagerProtocol) {
        self.symmetricKeyProvider = symmetricKeyProvider
        self.accessRepository = accessRepository
        self.itemRepository = itemRepository
        self.shareRepository = shareRepository
        self.matchUrls = matchUrls
        self.mapServiceIdentifierToURL = mapServiceIdentifierToURL
        self.arePasskeysAllowed = arePasskeysAllowed
        logger = .init(manager: logManager)
    }

    @concurrent
    func callAsFunction(userId: String,
                        identifiers: [ASCredentialServiceIdentifier],
                        params: ASPasskeyCredentialRequestParameters?) async throws -> CredentialsFetchResult {
        if params != nil, await !arePasskeysAllowed(userId: userId) {
            logger.info("Passkeys are disabled by the organization of user \(userId)")
            return try await CredentialsFetchResult(userId: userId,
                                                    vaults: shareRepository.getDecryptedShares(userId: userId),
                                                    searchableItems: [],
                                                    matchedItems: [],
                                                    notMatchedItems: [])
        }

        async let symmetricKey = symmetricKeyProvider.getSymmetricKey()
        async let plan = accessRepository.getPlan(userId: userId)
        async let shares = shareRepository.getDecryptedShares(userId: userId)
        async let encryptedItems = itemRepository.getActiveLogInItems(userId: userId)
        try await logger.debug("Mapping \(encryptedItems.count) encrypted items")

        let hiddenShareIds = try await shares.hiddenShareIds
        let filteredItems = try await encryptedItems.filter { !hiddenShareIds.contains($0.shareId) }

        if let params {
            return try await fetchPasskeys(userId: userId,
                                           params: params,
                                           symmetricKey: symmetricKey,
                                           vaults: shares,
                                           encryptedItems: filteredItems,
                                           plan: plan)
        }
        return try await fetchPasswords(userId: userId,
                                        identifiers: identifiers,
                                        symmetricKey: symmetricKey,
                                        vaults: shares,
                                        encryptedItems: filteredItems,
                                        plan: plan)
    }
}

private extension FetchCredentials {
    // swiftlint:disable:next function_parameter_count
    func fetchPasswords(userId: String,
                        identifiers: [ASCredentialServiceIdentifier],
                        symmetricKey: SymmetricKey,
                        vaults: [Share],
                        encryptedItems: [SymmetricallyEncryptedItem],
                        plan: Plan) async throws -> CredentialsFetchResult {
        let urls = identifiers.compactMap(mapServiceIdentifierToURL.callAsFunction)
        var searchableItems = [SearchableItem]()
        var matchedEncryptedItems = [ScoredSymmetricallyEncryptedItem]()
        var notMatchedEncryptedItems = [SymmetricallyEncryptedItem]()
        let allowedVaultIds = Set(vaults.autofillAllowedVaults.map(\.shareId))

        for encryptedItem in encryptedItems {
            let decryptedItem = try encryptedItem.getItemContent(symmetricKey: symmetricKey)
            guard allowedVaultIds.contains(decryptedItem.shareId) || plan.planType != .free,
                  let data = decryptedItem.loginItem else {
                continue
            }

            searchableItems.append(SearchableItem(from: decryptedItem, allVaults: vaults))

            var matchResults = [UrlMatchResult]()
            for autofillUrl in data.resolvedAutofillUrls where autofillUrl.mode != .never {
                guard let itemUrl = URL(string: autofillUrl.url) else { continue }
                for url in urls {
                    if autofillUrl.mode == .exact,
                       itemUrl.host()?.lowercased() != url.host()?.lowercased() {
                        continue
                    }
                    let result = try matchUrls(itemUrl, with: url)
                    if case .matched = result {
                        matchResults.append(result)
                    }
                }
            }

            if matchResults.isEmpty {
                notMatchedEncryptedItems.append(encryptedItem)
            } else {
                let totalScore = matchResults.reduce(into: 0) { partialResult, next in
                    partialResult += next.score
                }
                matchedEncryptedItems.append(.init(item: encryptedItem,
                                                   matchScore: totalScore))
            }
        }

        let matchedItems = try await matchedEncryptedItems.sorted()
            .parallelMap { try $0.item.toItemUiModel(symmetricKey) }
        let notMatchedItems = try await notMatchedEncryptedItems.sorted()
            .parallelMap { try $0.toItemUiModel(symmetricKey) }

        logger.debug("Mapped \(encryptedItems.count) encrypted items for password autofill.")
        logger.debug("\(vaults.count) vaults, \(searchableItems.count) searchable items")
        logger.debug("\(matchedItems.count) matched items, \(notMatchedItems.count) not matched items")
        return CredentialsFetchResult(userId: userId,
                                      vaults: vaults,
                                      searchableItems: searchableItems,
                                      matchedItems: matchedItems,
                                      notMatchedItems: notMatchedItems)
    }
}

private extension FetchCredentials {
    // swiftlint:disable:next function_parameter_count
    func fetchPasskeys(userId: String,
                       params: ASPasskeyCredentialRequestParameters,
                       symmetricKey: SymmetricKey,
                       vaults: [Share],
                       encryptedItems: [SymmetricallyEncryptedItem],
                       plan: Plan) async throws -> CredentialsFetchResult {
        var searchableItems = [SearchableItem]()
        var matchedEncryptedItems = [SymmetricallyEncryptedItem]()
        var notMatchedEncryptedItems = [SymmetricallyEncryptedItem]()

        let allowedVaultIds = Set(vaults.autofillAllowedVaults.map(\.shareId))

        for encryptedItem in encryptedItems {
            let decryptedItem = try encryptedItem.getItemContent(symmetricKey: symmetricKey)
            guard allowedVaultIds.contains(decryptedItem.shareId) || plan.planType != .free,
                  let data = decryptedItem.loginItem,
                  !data.passkeys.isEmpty else {
                continue
            }

            searchableItems.append(SearchableItem(from: decryptedItem, allVaults: vaults))

            if data.passkeys.map(\.rpID).contains(params.relyingPartyIdentifier) {
                matchedEncryptedItems.append(encryptedItem)
            } else {
                notMatchedEncryptedItems.append(encryptedItem)
            }
        }

        let matchedItems = try await matchedEncryptedItems.sorted()
            .parallelMap { try $0.toItemUiModel(symmetricKey) }
        let notMatchedItems = try await notMatchedEncryptedItems.sorted()
            .parallelMap { try $0.toItemUiModel(symmetricKey) }

        logger.debug("Mapped \(encryptedItems.count) encrypted items for passkey autofill.")
        logger.debug("\(vaults.count) vaults, \(searchableItems.count) searchable items")
        logger.debug("\(matchedItems.count) matched items, \(notMatchedItems.count) not matched items")
        return CredentialsFetchResult(userId: userId,
                                      vaults: vaults,
                                      searchableItems: searchableItems,
                                      matchedItems: matchedItems,
                                      notMatchedItems: notMatchedItems)
    }
}
