//
// PostbackConversionValue.swift
// Proton Pass - Created on 22/12/2025.
// Copyright (c) 2025 Proton Technologies AG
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

import AdAttributionKit
import Entities
import Foundation
import StoreKit

public protocol PostbackConversionValueUseCase: Sendable {
    func execute(_ event: ConversionValue) async throws
}

public extension PostbackConversionValueUseCase {
    func callAsFunction(_ event: ConversionValue) async throws {
        try await execute(event)
    }

    /// Non-async variant to use in non async context
    func callAsFunction(_ event: ConversionValue) {
        Task {
            try? await execute(event)
        }
    }
}

/// Actor so concurrent events can't lose each other's flags in the read-merge-save.
public actor PostbackConversionValue: PostbackConversionValueUseCase {
    private let userDefaults: UserDefaults
    private let key = "skanConversionValue"

    public init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
    }

    public func execute(_ event: ConversionValue) async throws {
        let value = ConversionValue(rawValue: userDefaults.integer(forKey: key)).union(event)
        // Saved before sending so a failed update is still carried by the next event
        userDefaults.set(value.rawValue, forKey: key)

        // swiftlint:disable:next todo
        // TODO: Use AdAttributionKit instead of StoreKit's SKAdNetwork

        // StoreKit's SKAdNetwork is deprecated but our ad networks
        // haven't fully supported AdAttributionKit so we keep this around
        try await SKAdNetwork.updatePostbackConversionValue(value.rawValue,
                                                            coarseValue: value.coarseValue.skAdNetworkValue,
                                                            lockWindow: value.locksPostback)
        // Enable this after removing StoreKit's SKAdNetwork
//        guard #available(iOS 17.4, *) else { return }
//        try await Postback.updateConversionValue(value.rawValue,
//                                                 coarseConversionValue: value.coarseValue.adAttributionKitValue,
//                                                 lockPostback: value.locksPostback)
    }
}

private extension Entities.CoarseConversionValue {
    var skAdNetworkValue: SKAdNetwork.CoarseConversionValue {
        switch self {
        case .low: .low
        case .medium: .medium
        case .high: .high
        }
    }

    // Enable this after removing StoreKit's SKAdNetwork
//    @available(iOS 17.4, *)
//    var adAttributionKitValue: AdAttributionKit.CoarseConversionValue {
//        switch self {
//        case .low: .low
//        case .medium: .medium
//        case .high: .high
//        }
//    }
}
