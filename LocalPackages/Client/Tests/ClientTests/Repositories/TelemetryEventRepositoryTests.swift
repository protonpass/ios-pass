//
// TelemetryEventRepositoryTests.swift
// Proton Pass - Created on 25/04/2023.
// Copyright (c) 2023 Proton Technologies AG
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
import Combine
import Core
import Entities
import EntitiesMocks
import Foundation
import ProtonCoreLogin
import ProtonCoreNetworking
import Testing

private final class MockedRemoteDatasource: RemoteTelemetryEventDatasourceProtocol {
    func send(userId: String, events: [Client.EventInfo]) async throws {}

    func send(events: [EventInfo]) async throws {}
}

private struct MockedCurrentDateProvider: CurrentDateProviderProtocol {
    var currentDate = Date.now
    func getCurrentDate() -> Date { currentDate }
}

@Suite(.tags(.repository))
struct TelemetryEventRepositoryTests {
    let localDatasource: LocalTelemetryEventDatasourceProtocol
    let localAccessDatasource: LocalAccessDatasourceProtocolMock
    let thresholdProvider: TelemetryThresholdProviderMock
    let userSettingsRepository: UserSettingsRepositoryProtocolMock
    let userManager: UserManagerProtocolMock
    let itemReadEventRepository: ItemReadEventRepositoryProtocolMock
    var sut: TelemetryEventRepositoryProtocol!

    init() {
        localDatasource = LocalTelemetryEventDatasource(databaseService: DatabaseService(inMemory: true))
        localAccessDatasource = .init()
        thresholdProvider = .init()
        userSettingsRepository = .init()
        userManager = .init()
        userManager.stubbedGetActiveUserDataResult = UserData.preview
        itemReadEventRepository = .init()
    }
}

extension TelemetryEventRepositoryTests {
    @Test mutating func `add new events`() async throws {
        // Given
        let userId1 = String.random()
        let userId2 = String.random()
        let userId3 = String.random()
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: CurrentDateProvider(),
                                                    thresholdProvider: thresholdProvider)
        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: LocalAccessDatasourceProtocolMock(),
                                       itemReadEventRepository: itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager)

        // When
        try await sut.addNewEvent(userId: userId1, type: .create(.login))
        try await sut.addNewEvent(userId: userId1, type: .read(.alias))
        try await sut.addNewEvent(userId: userId2, type: .update(.note))
        try await sut.addNewEvent(userId: userId3, type: .delete(.login))
        let events1 = try await localDatasource.getOldestEvents(count: 100, userId: userId1)
        let events2 = try await localDatasource.getOldestEvents(count: 100, userId: userId2)
        let events3 = try await localDatasource.getOldestEvents(count: 100, userId: userId3)

        // Then
        #expect(events1.count == 2)
        #expect(events1[0].type == .create(.login))
        #expect(events1[1].type == .read(.alias))

        #expect(events2.count == 1)
        #expect(events2[0].type == .update(.note))

        #expect(events3.count == 1)
        #expect(events3[0].type == .delete(.login))
    }

    @Test mutating func `auto generate threshold when current threshold is nil`() async throws {
        // Given
        userManager.stubbedGetAllUsersResult = []
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: CurrentDateProvider(),
                                                    thresholdProvider: thresholdProvider)
        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: localAccessDatasource,
                                       itemReadEventRepository: itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager)
        var threshold = await sut.scheduler.getThreshold()
        #expect(threshold == nil)

        // When
        let sendResult = try await sut.sendAllEventsIfApplicable()

        // Then
        threshold = await sut.scheduler.getThreshold()
        #expect(threshold != nil)
        #expect(sendResult == .thresholdNotReached)
        #expect(!itemReadEventRepository.invokedSendAllEventsfunction)
    }

    @Test mutating func `do not send event when threshold not reached`() async throws {
        // Given
        userManager.stubbedGetAllUsersResult = []
        let givenCurrentDate = Date.now
        var mockedCurrentDateProvider = MockedCurrentDateProvider()
        mockedCurrentDateProvider.currentDate = givenCurrentDate

        thresholdProvider.telemetryThreshold = givenCurrentDate.addingTimeInterval(1).timeIntervalSince1970
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: mockedCurrentDateProvider,
                                                    thresholdProvider: thresholdProvider)
        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: localAccessDatasource,
                                       itemReadEventRepository: itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager)

        // When
        let sendResult = try await sut.sendAllEventsIfApplicable()

        // Then
        #expect(sendResult == .thresholdNotReached)
        #expect(!itemReadEventRepository.invokedSendAllEventsfunction)
    }

    @Test mutating func `send all events and random new threshold if threshold is reached`() async throws {
        // Given
        let user1 = UserData.random()
        let user2 = UserData.random()
        let user3 = UserData.random()

        let userId1 = user1.user.ID
        let userId2 = user2.user.ID
        let userId3 = user3.user.ID

        let givenCurrentDate = Date.now
        var mockedCurrentDateProvider = MockedCurrentDateProvider()
        mockedCurrentDateProvider.currentDate = givenCurrentDate

        userManager.stubbedGetAllUsersResult = [user1, user2, user3]

        let nonMutatingSelf = self
        localAccessDatasource.closureGetAccess = {
            let userId = nonMutatingSelf.localAccessDatasource.invokedGetAccessParameters?.0 ?? ""
            let access: UserAccess = switch userId {
            case userId2:
                // Paid user
                    .init(userId: userId2,
                          access: Access.mock(plan: .mock(type: "plus")))
            case userId3:
                // Organization activity log user
                    .init(userId: userId3,
                          access: Access.mock(plan: .mock(organizationActivityLog: true)))
            default:
                // Free user
                    .init(userId: userId3,
                          access: Access.mock(plan: .mockFreePlan))
            }

            nonMutatingSelf.localAccessDatasource.stubbedGetAccessResult = access
        }

        userSettingsRepository.closureGetSettings = {
            let userId = nonMutatingSelf.userSettingsRepository.invokedGetSettingsParameters?.0 ?? ""
            let settings: UserSettings = switch userId {
            case userId2:
                // Paid user with telemetry turned off
                    .init(telemetry: false,
                          highSecurity: .default,
                          password: .init(mode: .singlePassword),
                          twoFactor: .init(type: .disabled),
                          flags: .init(edmOptOut: .optedIn))

            case userId3:
                // Organization activity log user with telemetry turned on
                    .init(telemetry: true,
                          highSecurity: .default,
                          password: .init(mode: .singlePassword),
                          twoFactor: .init(type: .disabled),
                          flags: .init(edmOptOut: .optedIn))

            default:
                // Free user with telemetry turned on
                    .init(telemetry: true,
                          highSecurity: .default,
                          password: .init(mode: .singlePassword),
                          twoFactor: .init(type: .disabled),
                          flags: .init(edmOptOut: .optedIn))
            }

            nonMutatingSelf.userSettingsRepository.stubbedGetSettingsResult = settings
        }

        thresholdProvider.telemetryThreshold = givenCurrentDate.addingTimeInterval(-1).timeIntervalSince1970
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: mockedCurrentDateProvider,
                                                    thresholdProvider: thresholdProvider)
        // Send only 1 event at a time to test if the while loop inside TelemetryEventRepository
        // works correctly when dealing with a large number of events
        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: localAccessDatasource,
                                       itemReadEventRepository: itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager,
                                       batchSize: 1)

        // When
        try await sut.addNewEvent(userId: userId1, type: .create(.login))
        try await sut.addNewEvent(userId: userId1, type: .read(.alias))
        try await sut.addNewEvent(userId: userId2, type: .update(.note))
        try await sut.addNewEvent(userId: userId3, type: .delete(.login))

        let sendResult = try await sut.sendAllEventsIfApplicable()
        let events1 = try await localDatasource.getOldestEvents(count: 100, userId: userId1)
        let events2 = try await localDatasource.getOldestEvents(count: 100, userId: userId2)
        let events3 = try await localDatasource.getOldestEvents(count: 100, userId: userId3)

        let threshold = await telemetryScheduler.getThreshold()
        let newThreshold = try #require(threshold)
        
        let intervalInSeconds = newThreshold.timeIntervalSince(givenCurrentDate)

        // Round to nearest second to avoid sub-second noise.
        let roundedSeconds = Int(intervalInSeconds.rounded())

        // Then
        #expect(sendResult == .allEventsSent(userIds: [userId3, userId1]))
        // No more events left in local db for all users
        #expect(events1.isEmpty)
        #expect(events2.isEmpty)
        #expect(events3.isEmpty)

        let minInterval = await telemetryScheduler.minIntervalInHours
        let maxInterval = await telemetryScheduler.maxIntervalInHours
        let minSeconds = minInterval * 3600
        let maxSeconds = maxInterval * 3600

        #expect((minSeconds...maxSeconds).contains(roundedSeconds))
        #expect(itemReadEventRepository.invokedSendAllEventsCount == 1)
    }

    @Test mutating func `remove all local events when threshold is reached but telemetry is off`() async throws {
        // Given
        let user = UserData.random()
        let userId = user.user.ID

        let givenCurrentDate = Date.now
        var mockedCurrentDateProvider = MockedCurrentDateProvider()
        mockedCurrentDateProvider.currentDate = givenCurrentDate

        userManager.stubbedGetAllUsersResult = [user]
        userSettingsRepository.stubbedGetSettingsResult = .init(telemetry: false,
                                                                highSecurity: .default,
                                                                password: .init(mode: .singlePassword),
                                                                twoFactor: .init(type: .disabled),
                                                                flags: .init(edmOptOut: .optedIn))

        let freeAccess = Access.mock(plan: .mockFreePlan)
        localAccessDatasource.stubbedGetAccessResult = .init(userId: userId, access: freeAccess)

        thresholdProvider.telemetryThreshold = givenCurrentDate.addingTimeInterval(-1).timeIntervalSince1970
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: mockedCurrentDateProvider,
                                                    thresholdProvider: thresholdProvider)
        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: localAccessDatasource,
                                       itemReadEventRepository: itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager)

        // When
        try await sut.addNewEvent(userId: userId, type: .create(.login))
        try await sut.addNewEvent(userId: userId, type: .read(.alias))
        try await sut.addNewEvent(userId: userId, type: .update(.note))
        try await sut.addNewEvent(userId: userId, type: .delete(.login))

        let sendResult = try await sut.sendAllEventsIfApplicable()
        let events = try await localDatasource.getOldestEvents(count: 100, userId: userId)
        let threshold = await telemetryScheduler.getThreshold()
        let newThreshold = try #require(threshold)
        
        let intervalInSeconds = newThreshold.timeIntervalSince(givenCurrentDate)

        // Round to nearest second to avoid sub-second noise.
        let roundedSeconds = Int(intervalInSeconds.rounded())

        // Then
        #expect(sendResult == .allEventsSent(userIds: []))
        #expect(events.isEmpty) // No more events left in local db
        let minInterval = await telemetryScheduler.minIntervalInHours
        let maxInterval = await telemetryScheduler.maxIntervalInHours
        let minSeconds = minInterval * 3600
        let maxSeconds = maxInterval * 3600
        #expect(roundedSeconds >= minSeconds)
        #expect(roundedSeconds <= maxSeconds)
        #expect(!itemReadEventRepository.invokedSendAllEventsfunction)
    }

    @Test mutating func `send item read events with activity log when threshold is reached but telemetry is off`() async throws {
        // Given
        let user = UserData.random()
        let userId = user.user.ID

        let givenCurrentDate = Date.now
        var mockedCurrentDateProvider = MockedCurrentDateProvider()
        mockedCurrentDateProvider.currentDate = givenCurrentDate

        thresholdProvider.telemetryThreshold = givenCurrentDate.addingTimeInterval(-1).timeIntervalSince1970
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: mockedCurrentDateProvider,
                                                    thresholdProvider: thresholdProvider)

        userManager.stubbedGetAllUsersResult = [user]
        userSettingsRepository.stubbedGetSettingsResult = .init(telemetry: false,
                                                                highSecurity: .default,
                                                                password: .init(mode: .singlePassword),
                                                                twoFactor: .init(type: .disabled),
                                                                flags: .init(edmOptOut: .optedIn))

        let activityLogAccess = Access.mock(plan: .mock(organizationActivityLog: true))
        localAccessDatasource.stubbedGetAccessResult = .init(userId: userId, access: activityLogAccess)

        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: localAccessDatasource,
                                       itemReadEventRepository: itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager)

        // When
        let sendResult = try await sut.sendAllEventsIfApplicable()

        // Then
        #expect(sendResult == .allEventsSent(userIds: []))
        #expect(itemReadEventRepository.invokedSendAllEventsfunction)
    }

    @Test mutating func `send item read events with activity log when threshold is reached`() async throws {
        // Given
        let user = UserData.random()
        let userId = user.user.ID

        let givenCurrentDate = Date.now
        var mockedCurrentDateProvider = MockedCurrentDateProvider()
        mockedCurrentDateProvider.currentDate = givenCurrentDate

        thresholdProvider.telemetryThreshold = givenCurrentDate.addingTimeInterval(-1).timeIntervalSince1970
        let telemetryScheduler = TelemetryScheduler(currentDateProvider: mockedCurrentDateProvider,
                                                    thresholdProvider: thresholdProvider)

        userManager.stubbedGetAllUsersResult = [user]
        userSettingsRepository.stubbedGetSettingsResult = .init(telemetry: true,
                                                                highSecurity: .default,
                                                                password: .init(mode: .singlePassword),
                                                                twoFactor: .init(type: .disabled),
                                                                flags: .init(edmOptOut: .optedIn))

        let activityLogAccess = Access.mock(plan: .mock(organizationActivityLog: true))
        localAccessDatasource.stubbedGetAccessResult = .init(userId: userId, access: activityLogAccess)

        sut = TelemetryEventRepository(localDatasource: localDatasource,
                                       remoteDatasource: MockedRemoteDatasource(),
                                       userSettingsRepository: userSettingsRepository,
                                       localAccessDatasource: localAccessDatasource,
                                       itemReadEventRepository:
                                        itemReadEventRepository,
                                       logManager: LogManager.dummyLogManager(),
                                       scheduler: telemetryScheduler,
                                       userManager: userManager,
                                       batchSize: 1)

        // When
        let sendResult = try await sut.sendAllEventsIfApplicable()

        // Then
        #expect(sendResult == .allEventsSent(userIds: [userId]))
        #expect(itemReadEventRepository.invokedSendAllEventsfunction)
    }

    @Test(arguments: [true, false])
    mutating func `item read events are sent before the threshold only with activity log`(activityLog: Bool)
        async throws {
        let users = [UserData.random(), UserData.random()]
        userManager.stubbedGetAllUsersResult = users
        localAccessDatasource.stubbedGetAccessResult =
            .init(userId: .random(), access: .mock(plan: .mock(organizationActivityLog: activityLog)))
        thresholdProvider.telemetryThreshold = Date.distantFuture.timeIntervalSince1970
        sut = makeSutForItemReads()

        let sendResult = try await sut.sendAllEventsIfApplicable()

        #expect(sendResult == .thresholdNotReached)
        #expect(itemReadEventRepository.invokedSendAllEventsCount == (activityLog ? users.count : 0))
    }

    @Test mutating func `one account failing to send item read events does not stop the others`() async throws {
        userManager.stubbedGetAllUsersResult = [UserData.random(), UserData.random()]
        localAccessDatasource.stubbedGetAccessResult =
            .init(userId: .random(), access: .mock(plan: .mock(organizationActivityLog: true)))
        itemReadEventRepository.sendAllEventsUserIdThrowableError3 = URLError(.notConnectedToInternet)
        thresholdProvider.telemetryThreshold = Date.distantFuture.timeIntervalSince1970
        sut = makeSutForItemReads()

        try await sut.sendAllEventsIfApplicable()

        #expect(itemReadEventRepository.invokedSendAllEventsCount == 2)
    }

    @Test mutating func `failing item read events do not block telemetry events when threshold is reached`()
        async throws {
        let user = UserData.random()
        userManager.stubbedGetAllUsersResult = [user]
        localAccessDatasource.stubbedGetAccessResult =
            .init(userId: user.user.ID, access: .mock(plan: .mock(organizationActivityLog: true)))
        userSettingsRepository.stubbedGetSettingsResult = .init(telemetry: true,
                                                                highSecurity: .default,
                                                                password: .init(mode: .singlePassword),
                                                                twoFactor: .init(type: .disabled),
                                                                flags: .init(edmOptOut: .optedIn))
        itemReadEventRepository.sendAllEventsUserIdThrowableError3 = URLError(.notConnectedToInternet)
        let pastThreshold = Date.now.addingTimeInterval(-1).timeIntervalSince1970
        thresholdProvider.telemetryThreshold = pastThreshold
        sut = makeSutForItemReads()

        let sendResult = try await sut.sendAllEventsIfApplicable()

        #expect(sendResult == .allEventsSent(userIds: [user.user.ID]))
        #expect(thresholdProvider.telemetryThreshold != pastThreshold)
    }
}

private extension TelemetryEventRepositoryTests {
    func makeSutForItemReads() -> TelemetryEventRepositoryProtocol {
        TelemetryEventRepository(localDatasource: localDatasource,
                                 remoteDatasource: MockedRemoteDatasource(),
                                 userSettingsRepository: userSettingsRepository,
                                 localAccessDatasource: localAccessDatasource,
                                 itemReadEventRepository: itemReadEventRepository,
                                 logManager: LogManager.dummyLogManager(),
                                 scheduler: TelemetryScheduler(currentDateProvider: CurrentDateProvider(),
                                                               thresholdProvider: thresholdProvider),
                                 userManager: userManager)
    }
}
