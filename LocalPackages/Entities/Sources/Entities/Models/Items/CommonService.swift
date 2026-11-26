//
// CommonService.swift
// Proton Pass - Created on 26/11/2026.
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

public enum CommonService: Sendable, CaseIterable {
    case google, netflix, instagram, payPal, spotify, amazon, somethingElse

    public var website: String? {
        switch self {
        case .google: "https://google.com"
        case .netflix: "https://netflix.com"
        case .instagram: "https://instagram.com"
        case .payPal: "https://paypal.com"
        case .spotify: "https://spotify.com"
        case .amazon: "https://amazon.com"
        case .somethingElse: nil
        }
    }
}
