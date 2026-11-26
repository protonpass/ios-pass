//
// OnboardingV3FirstLoginViewModelTests.swift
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

@testable import Screens
import Client
import DIComposition
import Entities
import FactoryTesting
import Testing

@MainActor
@Suite(.tags(.viewModel), .repositoryContainer)
struct OnboardingV3FirstLoginViewModelTests {
    private let strava = PopularService(title: "Strava", urls: ["https://www.strava.com"])

    @Test func `a common service is saved under its name`() {
        let sut = makeSut()
        sut.service = .netflix
        sut.website = "ignored"

        #expect(sut.title == "Netflix")
    }

    @Test func `a picked popular service is saved under its title and url`() {
        let sut = makeSut()
        sut.service = .somethingElse
        sut.website = "stra"

        sut.pick(strava)

        #expect(sut.website == "https://www.strava.com")
        #expect(sut.title == "Strava")
    }

    @Test func `editing the website after picking falls back to the typed text`() {
        let sut = makeSut()
        sut.service = .somethingElse
        sut.pick(strava)

        sut.website = " mysite.org "

        #expect(sut.title == "mysite.org")
    }

    @Test func `saving needs a title, username and password`() {
        let sut = makeSut()
        sut.service = .somethingElse
        sut.username = "john@proton.me"
        sut.password = "secret"
        #expect(!sut.canSave)

        sut.website = "mysite.org"
        #expect(sut.canSave)
    }

    @Test func `saving returns the login and clears the form`() {
        let sut = makeSut()
        sut.service = .somethingElse
        sut.pick(strava)
        sut.username = "john@proton.me"
        sut.password = "secret"

        let login = sut.makeLoginAndReset()

        #expect(login == OnboardingV3SavedLogin(title: "Strava", username: "john@proton.me"))
        #expect(sut.website.isEmpty && sut.username.isEmpty && sut.password.isEmpty)
        #expect(sut.pickedService == nil)
    }

    @Test func `suggestions come from the latest list served by the repository`() async {
        let netflix = PopularService(title: "Netflix", urls: ["https://www.netflix.com"])
        let sut = makeSut(emitting: [[netflix], [netflix, strava]])

        await sut.loadPopularServices()
        sut.website = "STR"

        #expect(sut.suggestions == [strava])
    }
}

private extension OnboardingV3FirstLoginViewModelTests {
    func makeSut(emitting lists: [[PopularService]] = []) -> OnboardingV3FirstLoginViewModel {
        RepositoryContainer.shared.popularServiceRepository.register { PopularServiceRepositoryStub(lists: lists) }
        return OnboardingV3FirstLoginViewModel()
    }
}

private struct PopularServiceRepositoryStub: PopularServiceRepositoryProtocol {
    let lists: [[PopularService]]

    func services() -> AsyncStream<[PopularService]> {
        AsyncStream { continuation in
            lists.forEach { continuation.yield($0) }
            continuation.finish()
        }
    }
}
