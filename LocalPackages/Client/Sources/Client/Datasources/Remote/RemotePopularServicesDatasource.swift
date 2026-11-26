//
// RemotePopularServicesDatasource.swift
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

import Core
import Entities
import Foundation

// sourcery: AutoMockable
public protocol RemotePopularServicesDatasourceProtocol: Sendable {
    func getPopularServices() async throws -> [PopularService]
}

public final class RemotePopularServicesDatasource: RemotePopularServicesDatasourceProtocol {
    private let session: URLSession
    private let urlString: String

    public init(session: URLSession = .shared, urlString: String = ProtonLink.popularServices) {
        self.session = session
        self.urlString = urlString
    }

    public func getPopularServices() async throws -> [PopularService] {
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([PopularService].self, from: data)
    }
}
