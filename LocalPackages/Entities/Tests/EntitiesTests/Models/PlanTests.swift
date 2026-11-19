//
// PlanTests.swift
// Proton Pass - Created on 22/05/2023.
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

@testable import Entities
import EntitiesMocks
import Testing

@Suite(.tags(.entity))
struct PlanTests {
    @Test func `only the free type is a free user`() {
        #expect(plan(type: "free", trialEnd: nil).isFreeUser)
        #expect(!plan(type: "plus", trialEnd: nil).isFreeUser)
        #expect(!plan(type: "business", trialEnd: nil).isFreeUser)
    }

    @Test func `trial is derived from a positive trial end`() {
        #expect(plan(type: "plus", trialEnd: .random(in: 1...1_000)).isInTrial)
        #expect(!plan(type: "plus", trialEnd: nil).isInTrial)
        #expect(!plan(type: "plus", trialEnd: 0).isInTrial)
    }

    @Test func `file attachments are allowed with storage`() {
        #expect(Plan.mock(type: "free", storageAllowed: true).fileAttachmentsAccess == .allowed)
        #expect(Plan.mock(storageAllowed: true).fileAttachmentsAccess == .allowed)
    }

    @Test func `plans without storage get the regular upsell unless flagged for b2b upsell`() {
        #expect(Plan.mock(type: "free", storageAllowed: false).fileAttachmentsAccess == .upsell)
        #expect(Plan.mock(type: "business", storageAllowed: false).fileAttachmentsAccess == .upsell)
        #expect(Plan.mock(type: "business",
                          manageSubscription: true,
                          storageAllowed: false,
                          b2bUpsell: true).fileAttachmentsAccess == .b2bUpsell(canUpgrade: true))
        #expect(Plan.mock(type: "business",
                          manageSubscription: false,
                          storageAllowed: false,
                          b2bUpsell: true).fileAttachmentsAccess == .b2bUpsell(canUpgrade: false))
    }
}

private extension PlanTests {
    func plan(type: String, trialEnd: Int?) -> Plan {
        .mock(type: type, trialEnd: trialEnd)
    }
}
