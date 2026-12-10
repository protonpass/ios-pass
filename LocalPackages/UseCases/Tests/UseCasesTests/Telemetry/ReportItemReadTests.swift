//
// ReportItemReadTests.swift
// Proton Pass - Created on 10/12/2026.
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

import ClientMocks
import CoreMocks
import Entities
import EntitiesMocks
import Testing
import UseCases

@Suite(.tags(.useCase))
struct ReportItemReadTests {
    @Test(arguments: [true, false])
    func `records and sends the read only when the organization activity log is enabled`(activityLog: Bool)
        async {
        let itemReadEventRepository = ItemReadEventRepositoryProtocolMock()
        let accessRepository = AccessRepositoryProtocolMock()
        accessRepository.stubbedGetAccessResult =
            .mock(access: .mock(plan: .mock(organizationActivityLog: activityLog)))
        let sut = ReportItemRead(itemReadEventRepository: itemReadEventRepository,
                                 accessRepository: accessRepository,
                                 logManager: LogManagerProtocolMock())
        let item = ItemContent(shareId: "share", itemUuid: "uuid", userId: "user",
                               item: .random(itemId: "item"),
                               name: "Note", note: "",
                               contentData: .note,
                               customFields: [],
                               simpleLoginNote: nil)

        await sut(item)

        #expect(accessRepository.invokedGetAccessParameters?.0 == "user")
        #expect(itemReadEventRepository.invokedAddEventCount == (activityLog ? 1 : 0))
        #expect(itemReadEventRepository.invokedSendAllEventsCount == (activityLog ? 1 : 0))
    }
}
