//
// ConversionValue.swift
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
//

public enum CoarseConversionValue: Sendable {
    case low, medium, high
}

/// SKAN fine conversion value following the bitmap shared across Proton apps,
/// so Singular and ad networks decode every app's postbacks with the same model.
/// Bits 3-4 form a 2-bit plan field where 0 is Plus and 1 is Unlimited.
public struct ConversionValue: OptionSet, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let signedIn = ConversionValue(rawValue: 1 << 0)
    public static let firstAction = ConversionValue(rawValue: 1 << 1)
    public static let yearlySubscription = ConversionValue(rawValue: 1 << 2)
    public static let planUnlimited = ConversionValue(rawValue: 1 << 3)
    public static let paidSubscription = ConversionValue(rawValue: 1 << 5)

    /// Product ids look like `iospass_<plan>_<months>_usd_auto_renewing`.
    /// Any plan other than the bundle decodes as Plus, as VPN does.
    public static func subscription(productId: String) -> ConversionValue {
        var value: ConversionValue = .paidSubscription
        if productId.contains("_12_") {
            value.insert(.yearlySubscription)
        }
        if productId.contains("_bundle") {
            value.insert(.planUnlimited)
        }
        return value
    }

    public var coarseValue: CoarseConversionValue {
        if contains(.paidSubscription) {
            .high
        } else if contains(.firstAction) {
            .medium
        } else {
            .low
        }
    }

    public var locksPostback: Bool {
        contains(.paidSubscription)
    }
}
