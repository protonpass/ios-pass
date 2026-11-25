//
// MakePassDashboardUrl.swift
// Proton Pass - Created on 25/11/2026.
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

@preconcurrency import ProtonCoreDoh

public protocol MakePassDashboardUrlUseCase: Sendable {
    /// - Parameter plan: Internal name of the plan to open the comparison for, `nil` for the plain dashboard
    func callAsFunction(comparing plan: String?) -> String
}

public struct MakePassDashboardUrl: MakePassDashboardUrlUseCase {
    private let doh: any DoHInterface

    public init(doh: any DoHInterface) {
        self.doh = doh
    }

    public func callAsFunction(comparing plan: String?) -> String {
        let url = "\(doh.getAccountHost())/pass/dashboard"
        guard let plan else { return url }
        return "\(url)?plan=\(plan)&target=compare"
    }
}
