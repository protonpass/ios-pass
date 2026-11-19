//
// MatchUrls.swift
// Proton Pass - Created on 02/05/2024.
// Copyright (c) 2024 Proton Technologies AG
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

import Entities
import Foundation
@preconcurrency import PassRustCore

public protocol MatchUrlsUseCase: Sendable {
    /// Returns the match scores of the candidates whose rules match `url`, unmatched candidates are left out
    func callAsFunction(_ url: URL, with candidates: [IDs: [Entities.AutofillUrl]]) -> [IDs: Int]
}

public struct MatchUrls: MatchUrlsUseCase {
    private let urlMatcher: any UrlMatcherProtocol

    public init(urlMatcher: any UrlMatcherProtocol = UrlMatcher()) {
        self.urlMatcher = urlMatcher
    }

    public func callAsFunction(_ url: URL, with candidates: [IDs: [Entities.AutofillUrl]]) -> [IDs: Int] {
        let rustCandidates = candidates.map { ids, autofillUrls in
            UrlMatchingCandidate(itemId: ids.itemId,
                                 shareId: ids.shareId,
                                 urlMode: autofillUrls.map(\.toRustAutofillUrl))
        }
        let results = urlMatcher.matchUrls(url: url.absoluteString,
                                           candidates: rustCandidates,
                                           privateDomains: nil)
        return Dictionary(results.map { (IDs(shareId: $0.shareId, itemId: $0.itemId), Int($0.score)) },
                          uniquingKeysWith: max)
    }
}

private extension Entities.AutofillUrl {
    var toRustAutofillUrl: PassRustCore.AutofillUrl {
        .init(url: url, mode: mode.toRustAutofillUrlMode)
    }
}

private extension Entities.AutofillUrlMode {
    var toRustAutofillUrlMode: PassRustCore.AutofillUrlMode {
        switch self {
        case .default:
            .default

        case .exact:
            .exact

        case .never:
            .never

        case .startWith:
            .startWith

        case .pattern:
            .pattern

        case .regularExpression:
            .regularExpression

        case .exactPath:
            .exactPath

        case .unrecognized:
            .default
        }
    }
}
