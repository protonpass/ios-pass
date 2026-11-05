//
// IsPasswordHidden.swift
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

import Client
import Entities

@MainActor
public protocol IsPasswordHiddenUseCase: Sendable {
    /// Answers `true` when the share can't be found or read, so an unknown share never reveals a password.
    func callAsFunction(shareId: String) async -> Bool
}

public struct IsPasswordHidden: IsPasswordHiddenUseCase {
    private let appContentManager: any AppContentManagerProtocol
    private let shareRepository: any ShareRepositoryProtocol

    public init(appContentManager: any AppContentManagerProtocol,
                shareRepository: any ShareRepositoryProtocol) {
        self.appContentManager = appContentManager
        self.shareRepository = shareRepository
    }

    public func callAsFunction(shareId: String) async -> Bool {
        if let share = appContentManager.getShareContent(for: shareId)?.share {
            return share.passwordHidden
        }
        guard let share = try? await shareRepository.getShare(shareId: shareId) else {
            return true
        }
        return share.passwordHidden
    }
}
