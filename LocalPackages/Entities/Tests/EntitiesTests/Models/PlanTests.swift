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

    @Test func `monitor features follow their entitlements`() {
        let entitled = Plan.mock(monitorInactive2FA: true,
                                 monitorDarkWeb: true,
                                 monitorCompromisedPasswords: true,
                                 monitorDeduplication: true)
        #expect(entitled.darkWebMonitorAccess == .allowed)
        #expect(WeaknessKind.allCases.allSatisfy { entitled.monitorAccess(for: $0) == .allowed })

        let basic = Plan.mock(monitorInactive2FA: false,
                              monitorDarkWeb: false,
                              monitorCompromisedPasswords: false,
                              monitorDeduplication: false)
        #expect(basic.darkWebMonitorAccess == .upsell)
        #expect(basic.monitorAccess(for: .weakPassword) == .allowed)
        #expect(basic.monitorAccess(for: .compromisedPassword) == .upsell)
        #expect(basic.monitorAccess(for: .reusedPassword) == .upsell)
        #expect(basic.monitorAccess(for: .missing2FA) == .upsell)
    }

    @Test func `reused passwords entitlement falls back to deduplication when absent`() {
        #expect(Plan.mock(monitorDeduplication: true).monitorAccess(for: .reusedPassword) == .allowed)
        #expect(Plan.mock(monitorDeduplication: false).monitorAccess(for: .reusedPassword) == .upsell)
        #expect(Plan.mock(monitorDeduplication: true, monitorReusedPasswords: false)
            .monitorAccess(for: .reusedPassword) == .upsell)
        #expect(Plan.mock(monitorDeduplication: false, monitorReusedPasswords: true)
            .monitorAccess(for: .reusedPassword) == .allowed)
    }

    @Test func `missing monitor features get the b2b upsell when flagged`() {
        let plan = Plan.mock(manageSubscription: false, monitorDarkWeb: false, b2bUpsell: true)
        #expect(plan.darkWebMonitorAccess == .b2bUpsell(canUpgrade: false))
    }

    @Test(arguments: [
        ("free", false, false, false, UpsellAudience.free),
        ("free", true, false, false, .none),
        ("plus", false, false, false, .none),
        ("business", false, true, true, .admin),
        ("business", false, true, false, .member),
        ("business", true, true, true, .admin),
        ("business", true, true, false, .member)
    ])
    func `upsell audience follows plan type and b2b flags`(type: String,
                                                           hideUpgrade: Bool,
                                                           b2bUpsell: Bool,
                                                           manageSubscription: Bool,
                                                           expected: UpsellAudience) {
        let sut = Plan.mock(type: type,
                            hideUpgrade: hideUpgrade,
                            manageSubscription: manageSubscription,
                            b2bUpsell: b2bUpsell)
        #expect(sut.upsellAudience == expected)
        #expect(sut.shouldUpsell == (expected != .none))
    }
}

private extension PlanTests {
    func plan(type: String, trialEnd: Int?) -> Plan {
        .mock(type: type, trialEnd: trialEnd)
    }
}
