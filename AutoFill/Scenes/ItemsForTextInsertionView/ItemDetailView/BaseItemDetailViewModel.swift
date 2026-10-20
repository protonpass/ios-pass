//
// BaseItemDetailViewModel.swift
// Proton Pass - Created on 09/10/2024.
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

import Combine
import DIComposition
import Entities
import FactoryKit
import Foundation
import Screens

@MainActor
class BaseItemDetailViewModel: ObservableObject {
    @Published private(set) var isFreeUser = false
    @Published private(set) var passkeysAllowed = true
    @Published var customSections: [CustomSection] = []

    let item: SelectedItem
    let selectedTextStream: SelectedTextStream
    let customFields: [CustomField]
    private var cancellables = Set<AnyCancellable>()

    @LazyInjected(\RouterContainer.mainUIKitSwiftUIRouter) private var router
    @LazyInjected(\ToolingContainer.logger) private var logger
    @LazyInjected(\ServiceContainer.upgradeChecker) var upgradeChecker
    @LazyInjected(\UseCasesContainer.arePasskeysAllowed) private var arePasskeysAllowed
    @LazyInjected(\RepositoryContainer.organizationRepository) private var organizationRepository

    var type: ItemContentType {
        item.content.type
    }

    init(item: SelectedItem, selectedTextStream: SelectedTextStream) {
        self.item = item
        self.selectedTextStream = selectedTextStream
        customFields = item.content.customFields
        bindValues()
        checkIfFreeUser()

        guard item.content.type == .login else { return }
        let userId = item.userId
        organizationRepository.passkeyPolicyChanges
            .filter { $0 == userId }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                loadPasskeyPolicy()
            }
            .store(in: &cancellables)
        loadPasskeyPolicy()
    }

    /// To be overidden by subclasses
    func bindValues() {}
}

private extension BaseItemDetailViewModel {
    func checkIfFreeUser() {
        Task { [weak self] in
            guard let self else { return }
            do {
                isFreeUser = try await upgradeChecker.isFreeUser(userId: item.userId)
            } catch {
                handle(error)
            }
        }
    }

    func loadPasskeyPolicy() {
        Task { [weak self] in
            guard let self else { return }
            passkeysAllowed = await arePasskeysAllowed(userId: item.userId)
        }
    }
}

extension BaseItemDetailViewModel {
    func autofill(_ text: String) {
        selectedTextStream.send(.init(value: text, item: item.content))
    }

    func handle(_ error: any Error,
                file: String = #file,
                function: String = #function,
                line: UInt = #line,
                column: UInt = #column) {
        logger.error(error, file: file, function: function, line: line, column: column)
        router.display(element: .displayErrorBanner(error))
    }

    func upgrade() {
        router.present(for: .upgradeFlow)
    }
}
