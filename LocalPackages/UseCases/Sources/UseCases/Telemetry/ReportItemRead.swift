//
// ReportItemRead.swift
// Proton Pass - Created on 11/06/2024.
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
//

import Client
import Core
import Entities
import Foundation

/// Records that an item was viewed and sends it right away when its account is entitled to the organization
/// activity log. Never throws: events that fail to send stay stored and are retried later.
public protocol ReportItemReadUseCase: Sendable {
    func callAsFunction(_ item: ItemContent) async
}

public struct ReportItemRead: ReportItemReadUseCase {
    private let itemReadEventRepository: any ItemReadEventRepositoryProtocol
    private let accessRepository: any AccessRepositoryProtocol
    private let logger: Logger

    public init(itemReadEventRepository: any ItemReadEventRepositoryProtocol,
                accessRepository: any AccessRepositoryProtocol,
                logManager: any LogManagerProtocol) {
        self.itemReadEventRepository = itemReadEventRepository
        self.accessRepository = accessRepository
        logger = .init(manager: logManager)
    }

    public func callAsFunction(_ item: ItemContent) async {
        do {
            let access = try await accessRepository.getAccess(userId: item.userId)
            guard access.access.plan.organizationActivityLog else { return }
            try await itemReadEventRepository.addEvent(userId: item.userId, item: item)
            try await itemReadEventRepository.sendAllEvents(userId: item.userId)
        } catch {
            logger.error(error)
        }
    }
}
