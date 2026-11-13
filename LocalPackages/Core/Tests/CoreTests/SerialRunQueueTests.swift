//
// SerialRunQueueTests.swift
// Proton Pass - Created on 13/11/2026.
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
import Testing

@Suite(.tags(.utilities))
struct SerialRunQueueTests {
    private let sut = SerialRunQueue()

    @Test func `runs never overlap`() async throws {
        let counter = RunCounter()

        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<10 {
                group.addTask { [sut] in
                    try await sut.run {
                        await counter.start()
                        try await Task.sleep(for: .milliseconds(1))
                        await counter.finish()
                    }
                }
            }
            try await group.waitForAll()
        }

        let maxRunning = await counter.maxRunning
        #expect(maxRunning == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func `a failing run frees the queue for the next one`() async throws {
        await #expect(throws: CancellationError.self) {
            try await sut.run { throw CancellationError() }
        }

        try await sut.run {}
    }

    @Test(.timeLimit(.minutes(1)))
    func `a failing run hands its turn to a waiting one`() async throws {
        let counter = RunCounter()

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<10 {
                group.addTask { [sut] in
                    try? await sut.run {
                        await counter.start()
                        try? await Task.sleep(for: .milliseconds(1))
                        await counter.finish()
                        throw CancellationError()
                    }
                }
            }
        }

        let finished = await counter.finished
        #expect(finished == 10)
    }
}

private actor RunCounter {
    private var running = 0
    private(set) var maxRunning = 0
    private(set) var finished = 0

    func start() {
        running += 1
        maxRunning = max(maxRunning, running)
    }

    func finish() {
        running -= 1
        finished += 1
    }
}
