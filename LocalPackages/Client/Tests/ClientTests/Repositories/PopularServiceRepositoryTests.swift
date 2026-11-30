//
// PopularServiceRepositoryTests.swift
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

@testable import Client
import ClientMocks
import CoreMocks
import Entities
import Foundation
import Testing

@Suite(.tags(.repository))
struct PopularServiceRepositoryTests {
    private let remoteDatasource = RemotePopularServicesDatasourceProtocolMock()
    private let localUrl = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).json")

    private func makeSut(local: [PopularService]?) throws -> PopularServiceRepository {
        if let local {
            try JSONEncoder().encode(local).write(to: localUrl)
        }
        return PopularServiceRepository(remoteDatasource: remoteDatasource,
                                        localServicesUrl: localUrl,
                                        logManager: LogManagerProtocolMock())
    }

    @Test func `serves local services first then merges remote ones by title`() async throws {
        let sut = try makeSut(local: [.init(title: "Strava", urls: ["https://strava.com"]),
                                      .init(title: "Netflix", urls: ["https://netflix.com"])])
        remoteDatasource.stubbedGetPopularServicesResult = [.init(title: "Strava", urls: ["https://strava.app"]),
                                                             .init(title: "Zoom", urls: ["https://zoom.us"])]

        let emitted = await Array(sut.services())

        #expect(emitted.map { $0.map(\.url) } == [
            ["https://strava.com", "https://netflix.com"],
            ["https://strava.app", "https://netflix.com", "https://zoom.us"]
        ])
    }

    @Test func `serves only local services when the fetch fails`() async throws {
        let local = [PopularService(title: "Netflix", urls: ["https://netflix.com"])]
        let sut = try makeSut(local: local)
        remoteDatasource.getPopularServicesThrowableError1 = URLError(.notConnectedToInternet)

        let emitted = await Array(sut.services())

        #expect(emitted == [local])
    }

    @Test func `serves only remote services when local ones can not be loaded`() async throws {
        let remote = [PopularService(title: "Zoom", urls: ["https://zoom.us"])]
        let sut = try makeSut(local: nil)
        remoteDatasource.stubbedGetPopularServicesResult = remote

        let emitted = await Array(sut.services())

        #expect(emitted == [remote])
    }

    @Test func `bundled services load`() async {
        let sut = PopularServiceRepository(remoteDatasource: remoteDatasource, logManager: LogManagerProtocolMock())
        remoteDatasource.getPopularServicesThrowableError1 = URLError(.notConnectedToInternet)

        let emitted = await Array(sut.services())

        #expect(emitted.first?.isEmpty == false)
    }
}

private extension Array {
    init(_ stream: AsyncStream<Element>) async {
        var result = [Element]()
        for await element in stream {
            result.append(element)
        }
        self = result
    }
}
