//
// PopularServiceRepository.swift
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
public protocol PopularServiceRepositoryProtocol: Sendable {
    /// Yields the bundled services first (if they load), then the bundled ones merged with the remote ones
    /// (if they can be fetched), then finishes.
    func services() -> AsyncStream<[PopularService]>
}

public final class PopularServiceRepository: PopularServiceRepositoryProtocol {
    private let remoteDatasource: any RemotePopularServicesDatasourceProtocol
    private let localServicesUrl: URL?
    private let logger: Logger

    public init(remoteDatasource: any RemotePopularServicesDatasourceProtocol,
                localServicesUrl: URL? = nil,
                logManager: any LogManagerProtocol) {
        self.remoteDatasource = remoteDatasource
        self.localServicesUrl = localServicesUrl ??
            Bundle.module.url(forResource: "popular-services", withExtension: "json")
        logger = .init(manager: logManager)
    }

    public func services() -> AsyncStream<[PopularService]> {
        AsyncStream { continuation in
            let task = Task {
                let local = loadLocalServices()
                if !local.isEmpty {
                    continuation.yield(local)
                }
                do {
                    let remote = try await remoteDatasource.getPopularServices()
                    continuation.yield(local.merged(with: remote))
                } catch {
                    logger.error(message: "Failed to fetch popular services", error: error)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

private extension PopularServiceRepository {
    func loadLocalServices() -> [PopularService] {
        do {
            guard let localServicesUrl else {
                logger.error("Local popular services URL not found")
                return []
            }
            let data = try Data(contentsOf: localServicesUrl)
            let services = try JSONDecoder().decode([PopularService].self, from: data)
            logger.trace("Loaded \(services.count) local popular services")
            return services
        } catch {
            logger.error(message: "Failed to load local popular services", error: error)
            return []
        }
    }
}
