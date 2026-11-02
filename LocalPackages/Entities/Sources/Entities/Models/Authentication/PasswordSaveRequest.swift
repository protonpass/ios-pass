//
// PasswordSaveRequest.swift
// Proton Pass - Created on 29/10/2026.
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

@preconcurrency import AuthenticationServices
import Foundation

public struct PasswordSaveRequest: Sendable, Equatable {
    public enum Event: Sendable, Equatable {
        case userInitiated, formDidDisappear, generatedPasswordFilled
    }

    public let serviceIdentifier: ASCredentialServiceIdentifier
    public let title: String?
    public let username: String
    public let password: String
    public let event: Event

    public init(serviceIdentifier: ASCredentialServiceIdentifier,
                title: String?,
                username: String,
                password: String,
                event: Event) {
        self.serviceIdentifier = serviceIdentifier
        self.title = title
        self.username = username
        self.password = password
        self.event = event
    }

    /// Apple asks providers not to prompt for a filled generated password:
    /// a user-initiated or form-disappearance request follows it.
    public var canPromptUser: Bool {
        event != .generatedPasswordFilled
    }

    public var appName: String? {
        guard #available(iOS 26.2, macOS 26.2, *), serviceIdentifier.type == .app else { return nil }
        return serviceIdentifier.displayName ?? serviceIdentifier.identifier
    }

    public var website: String? {
        guard let url = serviceURL, let scheme = url.scheme, let host = url.host else { return nil }
        return "\(scheme)://\(host)"
    }

    public var serviceName: String {
        appName ?? serviceURL?.host ?? serviceIdentifier.identifier
    }

    public var proposedTitle: String {
        if let appName {
            return appName
        }
        if let title, !title.isEmpty {
            return title
        }
        return serviceURL?.host ?? serviceIdentifier.identifier
    }

    public var creationType: ItemCreationType {
        .login(title: proposedTitle,
               email: username,
               password: password,
               url: website,
               autofill: false,
               passwordLocked: true)
    }
}

private extension PasswordSaveRequest {
    var serviceURL: URL? {
        guard appName == nil else { return nil }
        let identifier = serviceIdentifier.identifier
        if let url = URL(string: identifier), url.scheme != nil {
            return url
        }
        return URL(string: "https://\(identifier)")
    }
}

#if os(iOS)
@available(iOS 26.2, *)
public extension PasswordSaveRequest {
    init(_ request: ASSavePasswordRequest) {
        let event: Event = switch request.event {
        case .userInitiated: .userInitiated
        case .formDidDisappear: .formDidDisappear
        case .generatedPasswordFilled: .generatedPasswordFilled
        @unknown default: .userInitiated
        }
        self.init(serviceIdentifier: request.serviceIdentifier,
                  title: request.title,
                  username: request.credential.user,
                  password: request.credential.password,
                  event: event)
    }
}
#endif
