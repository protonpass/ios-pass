//
// ConversionValueTests.swift
// Proton Pass - Created on 24/11/2026.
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

import Entities
import Testing

@Suite(.tags(.entity))
struct ConversionValueTests {
    @Test(arguments: [("iospass_pass2023_1_usd_auto_renewing", 32),
                      ("iospass_pass2023_12_usd_auto_renewing", 36),
                      ("iospass_bundle2022_1_usd_auto_renewing", 40),
                      ("iospass_bundle2022_12_usd_auto_renewing", 44)])
    func `a subscription encodes paid, plan and cycle per the shared bitmap`(productId: String,
                                                                               rawValue: Int) {
        #expect(ConversionValue.subscription(productId: productId).rawValue == rawValue)
    }

    @Test func `a signed-in user who saved an item and bought yearly Unlimited decodes as 47`() {
        let value: ConversionValue = [.signedIn,
                                      .firstAction,
                                      .subscription(productId: "iospass_bundle2022_12_usd_auto_renewing")]
        #expect(value.rawValue == 47)
    }

    @Test(arguments: [([], .low, false),
                      ([.signedIn], .low, false),
                      ([.firstAction], .medium, false),
                      ([.signedIn, .firstAction], .medium, false),
                      ([.signedIn, .paidSubscription], .high, true)] as [(ConversionValue, CoarseConversionValue, Bool)])
    func `coarse value and lock follow the highest milestone reached`(value: ConversionValue,
                                                                       coarse: CoarseConversionValue,
                                                                       locks: Bool) {
        #expect(value.coarseValue == coarse)
        #expect(value.locksPostback == locks)
    }
}
