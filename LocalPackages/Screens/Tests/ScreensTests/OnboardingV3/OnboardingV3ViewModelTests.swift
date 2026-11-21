//
// OnboardingV3ViewModelTests.swift
// Proton Pass - Created on 19/11/2026.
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
import Testing

@MainActor
@Suite(.tags(.viewModel))
struct OnboardingV3ViewModelTests {
    private let login = OnboardingV3SavedLogin(website: "Netflix", username: "john@proton.me")

    @Test func `stages go from import to upsell and stop there`() {
        let sut = OnboardingV3ViewModel()
        var visited = [sut.stage]

        for _ in 0..<10 {
            sut.goToNextStage()
            if sut.stage != visited.last {
                visited.append(sut.stage)
            }
        }

        #expect(visited == [.importing, .biometric, .autofill, .browserExtension, .upsell])
    }

    @Test func `leaving the import stage clears its navigation`() {
        let sut = OnboardingV3ViewModel()
        sut.select(.onePassword)
        sut.startImport(from: .onePassword)

        sut.goToNextStage()

        #expect(sut.stage == .biometric)
        #expect(sut.importPath.isEmpty)
    }

    @Test func `importing from a provider shows its instructions then the progress`() {
        let sut = OnboardingV3ViewModel()

        sut.select(.bitwarden)
        sut.startImport(from: .bitwarden)

        #expect(sut.importPath == [.instructions(.bitwarden), .progress(.bitwarden)])
    }

    @Test func `saving a login records it and shows the saved screen`() {
        let sut = OnboardingV3ViewModel()
        sut.createLogin()

        sut.save(login)

        #expect(sut.savedLogins == [login])
        #expect(sut.importPath == [.firstLogin, .loginSaved])
    }

    @Test func `adding another login goes back to the form and keeps the saved ones`() {
        let sut = OnboardingV3ViewModel()
        sut.createLogin()
        sut.save(login)

        sut.addAnotherLogin()

        #expect(sut.importPath == [.firstLogin])
        #expect(sut.savedLogins == [login])
    }
}
