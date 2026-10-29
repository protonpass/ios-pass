//
// UpdateLoginPassword.swift
// Proton Pass - Created on 29/10/2026.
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
import Entities

public protocol UpdateLoginPasswordUseCase: Sendable {
    /// Every other field of the login is left unchanged.
    func callAsFunction(item: any ItemIdentifiable, password: String) async throws -> ItemContent
}

public struct UpdateLoginPassword: UpdateLoginPasswordUseCase {
    private let itemRepository: any ItemRepositoryProtocol

    public init(itemRepository: any ItemRepositoryProtocol) {
        self.itemRepository = itemRepository
    }

    public func callAsFunction(item: any ItemIdentifiable, password: String) async throws -> ItemContent {
        guard let content = try await itemRepository.getItemContent(shareId: item.shareId,
                                                                    itemId: item.itemId) else {
            throw PassError.itemNotFound(item)
        }
        guard content.loginItem != nil else {
            throw PassError.credentialProvider(.notLogInItem)
        }

        var newContent = content.protobuf
        newContent.content.login.password = password
        try await itemRepository.updateItem(userId: content.userId,
                                            oldItem: content.item,
                                            newItemContent: newContent,
                                            shareId: content.shareId)

        guard let updatedContent = try await itemRepository.getItemContent(shareId: item.shareId,
                                                                           itemId: item.itemId) else {
            throw PassError.itemNotFound(item)
        }
        return updatedContent
    }
}
