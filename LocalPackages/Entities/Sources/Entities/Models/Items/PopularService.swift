//
// PopularService.swift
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

import Foundation

public struct PopularService: Sendable, Hashable, Codable {
    public let title: String
    public let urls: [String]

    public init(title: String, urls: [String]) {
        self.title = title
        self.urls = urls
    }

    public var url: String? {
        urls.first
    }

    public var domain: String? {
        url.flatMap(URL.init(string:))?.host()
    }
}

public extension [PopularService] {
    /// Services from `other` replace those with the same title, new ones are appended.
    func merged(with other: [PopularService]) -> [PopularService] {
        let replacements = Dictionary(other.map { ($0.title, $0) }, uniquingKeysWith: { _, last in last })
        let titles = Set(map(\.title))
        return map { replacements[$0.title] ?? $0 } + other.filter { !titles.contains($0.title) }
    }

    /// Services whose title or any of their URLs contains the query, title matches first.
    func matching(_ query: String, limit: Int = 3) -> [PopularService] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        let titleMatches = filter { $0.title.localizedStandardContains(query) }
        let urlMatches = filter { service in
            !titleMatches.contains(service) && service.urls.contains { $0.localizedStandardContains(query) }
        }
        return Array((titleMatches + urlMatches).prefix(limit))
    }
}
