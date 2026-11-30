//
// PopularServiceTests.swift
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

import Entities
import Testing

@Suite(.tags(.entity))
struct PopularServiceTests {
    private let instagram = PopularService(title: "Instagram", urls: ["https://www.instagram.com"])
    private let strava = PopularService(title: "Strava", urls: ["https://www.strava.com"])
    private let stripe = PopularService(title: "Stripe", urls: ["https://dashboard.stripe.com"])

    @Test func `matches title or url ignoring case`() {
        let services = [instagram, strava, stripe]
        #expect(services.matching("STR") == [strava, stripe])
        #expect(services.matching("dashboard") == [stripe])
        #expect(services.matching("www.insta") == [instagram])
        #expect(services.matching("DASHBOARD.Stripe") == [stripe])
    }

    @Test func `title matches come before url matches`() {
        let dashlane = PopularService(title: "Dashlane", urls: ["https://www.dashlane.com"])
        #expect([stripe, dashlane].matching("dash") == [dashlane, stripe])
    }

    @Test func `matches any url, not only the first`() {
        let twitter = PopularService(title: "X", urls: ["https://x.com", "https://twitter.com"])
        #expect([twitter, strava].matching("twitter") == [twitter])
    }

    @Test func `blank query matches nothing`() {
        #expect([instagram].matching("  ").isEmpty)
    }

    @Test func `domain is the host of the first url`() {
        #expect(strava.domain == "www.strava.com")
        #expect(stripe.domain == "dashboard.stripe.com")
    }

    @Test func `merging replaces services with the same title and appends new ones in order`() {
        let updatedStrava = PopularService(title: "Strava", urls: ["https://strava.app"])

        let merged = [instagram, strava].merged(with: [stripe, updatedStrava])

        #expect(merged == [instagram, updatedStrava, stripe])
    }
}
