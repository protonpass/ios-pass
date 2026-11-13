//
// SerialRunQueue.swift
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

/// Runs one operation at a time, in the caller's task, so cancelling the caller cancels the run.
/// A finishing run hands its turn straight to the oldest waiter.
public actor SerialRunQueue {
    private var isRunning = false
    private var waiters = [CheckedContinuation<Void, Never>]()

    public init() {}

    public func run(_ operation: @Sendable () async throws -> Void) async throws {
        if isRunning {
            await withCheckedContinuation { waiters.append($0) }
        } else {
            isRunning = true
        }
        defer {
            if waiters.isEmpty {
                isRunning = false
            } else {
                waiters.removeFirst().resume()
            }
        }
        try await operation()
    }
}
