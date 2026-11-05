//
// CxpExportTests.swift
// Proton Pass - Created on 05/11/2026.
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

@testable import UseCases
import Entities
import EntitiesMocks
import Foundation
import PassRustCore
import Testing

@Suite(.tags(.cxp))
struct CxpExportTests {
    @Test func `export blanks the password of a restricted login`() throws {
        let restricted = Entities.Share.random(shareRoleID: ShareRole.read.rawValue, flags: 2)

        let exported = try login().exported(under: restricted)

        #expect(exported.loginItem?.password == "")
        #expect(exported.loginItem?.username == "john")
        #expect(exported.title == "Proton")
    }

    @Test func `export keeps the password of an unrestricted login`() throws {
        let unrestricted = Entities.Share.random(shareRoleID: ShareRole.read.rawValue, flags: 0)

        let exported = try login().exported(under: unrestricted)

        #expect(exported.loginItem?.password == "hunter2")
    }
}

private extension CxpExportTests {
    func login() throws -> ItemData {
        let protobuf = ItemContentProtobuf(name: "Proton",
                                           note: "",
                                           itemUuid: UUID().uuidString,
                                           data: .login(.init(email: "john@proton.me",
                                                              username: "john",
                                                              password: "hunter2",
                                                              totpUri: "",
                                                              urls: ["https://proton.me"],
                                                              autofillUrls: [],
                                                              allowedAndroidApps: [],
                                                              passkeys: [])),
                                           customFields: [])
        return try ProtonPassSerialization().itemDataDeserialize(data: protobuf.data())
    }
}

private extension ItemData {
    var loginItem: LoginItem? {
        if case let .login(login) = content {
            login
        } else {
            nil
        }
    }
}
