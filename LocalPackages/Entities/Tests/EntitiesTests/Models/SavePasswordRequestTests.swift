//
// SavePasswordRequestTests.swift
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

import AuthenticationServices
import Entities
import Testing

@Suite(.tags(.entity))
struct SavePasswordRequestTests {
    @Test func `a filled generated password cannot prompt the user`() {
        #expect(!request(event: .generatedPasswordFilled).canPromptUser)
    }

    @Test(arguments: [SavePasswordRequest.Event.userInitiated, .formDidDisappear])
    func `user initiated and form disappearance can prompt the user`(event: SavePasswordRequest.Event) {
        #expect(request(event: event).canPromptUser)
    }

    @Test func `the proposed title is the request title`() {
        #expect(request(title: "Netflix").proposedTitle == "Netflix")
    }

    @Test(arguments: [nil, ""])
    func `the proposed title falls back to the service host`(title: String?) {
        let sut = request(identifier: .init(identifier: "https://www.netflix.com/login", type: .URL),
                          title: title)

        #expect(sut.proposedTitle == "www.netflix.com")
    }

    @Test func `a domain identifier gets an https website`() {
        let sut = request(identifier: .init(identifier: "netflix.com", type: .domain))

        #expect(sut.website == "https://netflix.com")
    }

    @Test func `a URL identifier keeps only scheme and host`() {
        let sut = request(identifier: .init(identifier: "https://www.netflix.com/login?next=home", type: .URL))

        #expect(sut.website == "https://www.netflix.com")
    }

    @Test func `the creation type prefills the request and locks the password`() {
        let sut = request(identifier: .init(identifier: "https://www.netflix.com/login", type: .URL),
                          title: "Netflix")

        #expect(sut.creationType == .login(title: "Netflix",
                                           email: "eric@proton.me",
                                           password: "s3cret-Pass",
                                           url: "https://www.netflix.com",
                                           autofill: false,
                                           passwordLocked: true))
    }

    @Test func `an identifier without a host has no website and is its own title`() {
        let sut = request(identifier: .init(identifier: "about:blank", type: .URL))

        #expect(sut.website == nil)
        #expect(sut.proposedTitle == "about:blank")
    }

    @Test func `a web identifier has no app name`() {
        #expect(request().appName == nil)
    }

    @Test func `the service name is the host even when the request has a title`() {
        let sut = request(identifier: .init(identifier: "https://www.netflix.com/login", type: .URL),
                          title: "Netflix")

        #expect(sut.serviceName == "www.netflix.com")
    }

    @Test func `a domain identifier is its own service name`() {
        #expect(request().serviceName == "netflix.com")
    }

    @Test func `an identifier without a host is its own service name`() {
        #expect(request(identifier: .init(identifier: "about:blank", type: .URL)).serviceName == "about:blank")
    }

    #if os(iOS)
    @available(iOS 26.2, *)
    @Test func `an app identifier proposes the display name as title and no website`() {
        let sut = request(identifier: .init(identifier: "ABCDE12345.com.netflix.Netflix",
                                            type: .app,
                                            displayName: "Netflix"),
                          title: "Sign in")

        #expect(sut.appName == "Netflix")
        #expect(sut.proposedTitle == "Netflix")
        #expect(sut.website == nil)
        #expect(sut.creationType == .login(title: "Netflix",
                                           email: "eric@proton.me",
                                           password: "s3cret-Pass",
                                           url: nil,
                                           autofill: false,
                                           passwordLocked: true))
    }

    @available(iOS 26.2, *)
    @Test func `an app identifier without a display name is named by its identifier`() {
        let sut = request(identifier: .init(identifier: "ABCDE12345.com.netflix.Netflix", type: .app))

        #expect(sut.appName == "ABCDE12345.com.netflix.Netflix")
        #expect(sut.website == nil)
    }

    @available(iOS 26.2, *)
    @Test func `an app identifier is named by its display name`() {
        let sut = request(identifier: .init(identifier: "ABCDE12345.com.netflix.Netflix",
                                            type: .app,
                                            displayName: "Netflix"),
                          title: "Sign in")

        #expect(sut.serviceName == "Netflix")
    }

    @available(iOS 26.2, *)
    @Test func `username and password come from the request credential`() {
        let sut = SavePasswordRequest(asRequest(title: "Netflix", event: .userInitiated))

        #expect(sut.username == "eric@proton.me")
        #expect(sut.password == "s3cret-Pass")
        #expect(sut.title == "Netflix")
        #expect(sut.serviceIdentifier.identifier == "https://www.netflix.com/login")
    }

    @available(iOS 26.2, *)
    @Test func `each save request event maps to its own event`() {
        #expect(SavePasswordRequest(asRequest(event: .userInitiated)).event == .userInitiated)
        #expect(SavePasswordRequest(asRequest(event: .formDidDisappear)).event == .formDidDisappear)
        #expect(SavePasswordRequest(asRequest(event: .generatedPasswordFilled)).event == .generatedPasswordFilled)
    }
    #endif
}

private extension SavePasswordRequestTests {
    func request(identifier: ASCredentialServiceIdentifier = .init(identifier: "netflix.com", type: .domain),
                 title: String? = nil,
                 event: SavePasswordRequest.Event = .userInitiated) -> SavePasswordRequest {
        .init(serviceIdentifier: identifier,
              title: title,
              username: "eric@proton.me",
              password: "s3cret-Pass",
              event: event)
    }

    #if os(iOS)
    @available(iOS 26.2, *)
    func asRequest(title: String? = nil, event: ASSavePasswordRequest.Event) -> ASSavePasswordRequest {
        .init(serviceIdentifier: .init(identifier: "https://www.netflix.com/login", type: .URL),
              credential: .init(user: "eric@proton.me", password: "s3cret-Pass"),
              title: title,
              sessionID: "session",
              event: event)
    }
    #endif
}
