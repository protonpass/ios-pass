//
// OnboardingV3FirstLoginViewModel.swift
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
import DIComposition
import Entities
import FactoryKit
import Foundation
import Observation

@Observable
final class OnboardingV3FirstLoginViewModel: DeinitPrintable {
    var service: CommonService = .google
    var website = ""
    var username = ""
    var password = ""
    private(set) var pickedService: PopularService?
    private(set) var popularServices: [PopularService] = []

    private let popularServiceRepository = dependency(\RepositoryContainer.popularServiceRepository)

    deinit { print(deinitMessage) }

    var title: String {
        guard service == .somethingElse else { return service.name }
        if let pickedService, pickedService.url == website {
            return pickedService.title
        }
        return website.trimmingCharacters(in: .whitespaces)
    }

    var canSave: Bool {
        !title.isEmpty && !username.isEmpty && !password.isEmpty
    }

    var suggestions: [PopularService] {
        popularServices.matching(website)
    }

    func loadPopularServices() async {
        for await services in popularServiceRepository.services() {
            popularServices = services
        }
    }

    func pick(_ service: PopularService) {
        guard let url = service.url else { return }
        pickedService = service
        website = url
    }

    func makeLoginAndReset() -> OnboardingV3SavedLogin {
        let login = OnboardingV3SavedLogin(title: title, username: username)
        website = ""
        pickedService = nil
        username = ""
        password = ""
        return login
    }
}
