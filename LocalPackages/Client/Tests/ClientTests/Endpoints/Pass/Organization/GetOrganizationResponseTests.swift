//
// GetOrganizationResponseTests.swift
// Proton Pass - Created on 08/09/2026.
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

@testable import Client
import Entities
import Testing

@Suite(.tags(.endpoint))
struct GetOrganizationResponseTests {
    private func json(extraField: String) -> String {
        """
        {
          "Code": 1000,
          "Organization": {
            "CanUpdate": true,
            "Settings": {
              "ShareMode": 1,
              "ItemShareMode": 1,
              "PublicLinkMode": 1,
              "ForceLockSeconds": 900,
              "ExportMode": 1,
              "VaultCreateMode": 0,
              "AliasCreateMode": 0\(extraField)
            }
          }
        }
        """
    }

    @Test func `Decode CanStorePasskey allowed`() throws {
        let sut = try GetOrganizationResponse.decode(from: json(extraField: #","CanStorePasskey": 0"#))
        #expect(sut.organization?.settings?.canStorePasskey == .allowed)
        #expect(sut.organization?.settings?.passkeysAllowed == true)
    }

    @Test func `Decode CanStorePasskey disabled`() throws {
        let sut = try GetOrganizationResponse.decode(from: json(extraField: #","CanStorePasskey": 1"#))
        #expect(sut.organization?.settings?.canStorePasskey == .disabled)
        #expect(sut.organization?.settings?.passkeysAllowed == false)
    }

    @Test func `Decode missing CanStorePasskey as allowed`() throws {
        let sut = try GetOrganizationResponse.decode(from: json(extraField: ""))
        #expect(sut.organization?.settings?.canStorePasskey == nil)
        #expect(sut.organization?.settings?.passkeysAllowed == true)
    }

    @Test func `Decode unknown CanStorePasskey without failing the whole payload`() throws {
        let sut = try GetOrganizationResponse.decode(from: json(extraField: #","CanStorePasskey": 7"#))
        let settings = try #require(sut.organization?.settings)
        #expect(settings.canStorePasskey == .allowed)
        #expect(settings.forceLockSeconds == 900)
        #expect(settings.shareMode == .restricted)
    }

    @Test(arguments: [
        (#","CanStoreTotp": 0"#, Organization.CanStoreTotpMode.allowed, true),
        (#","CanStoreTotp": 1"#, .disabled, false),
        ("", nil, true),
        (#","CanStoreTotp": 7"#, .allowed, true)
    ])
    func `Decode CanStoreTotp leniently`(field: String,
                                         expectedMode: Organization.CanStoreTotpMode?,
                                         expectedAllowed: Bool) throws {
        let sut = try GetOrganizationResponse.decode(from: json(extraField: field))
        let settings = try #require(sut.organization?.settings)
        #expect(settings.canStoreTotp == expectedMode)
        #expect(settings.totpAllowed == expectedAllowed)
        #expect(settings.forceLockSeconds == 900)
    }
}
