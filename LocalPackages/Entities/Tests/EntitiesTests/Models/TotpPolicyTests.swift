//
// TotpPolicyTests.swift
// Proton Pass - Created on 16/11/2026.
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

import Entities
import EntitiesMocks
import Testing

@Suite(.tags(.entity))
struct TotpPolicyTests {
    @Test func `a new item loses its login totp and every totp field`() {
        let stripped = [login(totpUri: "otpauth://new", extraTotps: ["otpauth://extra"]),
                        custom, sshKey, wifi, identity].map { $0.keepingTotps(of: nil) }

        #expect(stripped[0].content.login.totpUri.isEmpty)
        #expect(stripped[0].content.login.password == "secret")
        #expect(stripped[0].extraFields == [text])
        #expect(stripped[1].content.custom.sections.map(\.sectionFields) == [[text]])
        #expect(stripped[2].content.sshKey.sections.map(\.sectionFields) == [[text]])
        #expect(stripped[3].content.wifi.sections.map(\.sectionFields) == [[text]])
        let identity = stripped[4].content.identity
        #expect(identity.extraPersonalDetails == [text])
        #expect(identity.extraAddressDetails == [text])
        #expect(identity.extraContactDetails == [text])
        #expect(identity.extraWorkDetails == [text])
        #expect(identity.extraSections.map(\.sectionFields) == [[text]])
        #expect(stripped.allSatisfy { $0.extraFields == [text] })
    }

    @Test func `totps the source already holds are kept`() {
        let item = login(totpUri: "otpauth://old", extraTotps: ["otpauth://extra"])
        #expect(item.keepingTotps(of: item) == item)
        #expect(custom.keepingTotps(of: custom) == custom)
        #expect(identity.keepingTotps(of: identity) == identity)
    }

    @Test func `a login totp rewritten on save is restored to the source value`() {
        let source = login(totpUri: "JBSWY3DPEHPK3PXP")
        let edited = login(totpUri: "otpauth://totp/?secret=JBSWY3DPEHPK3PXP")
        #expect(edited.keepingTotps(of: source) == source)
    }

    @Test func `removed totps stay removed`() {
        let source = login(totpUri: "otpauth://old", extraTotps: ["otpauth://extra"])
        let edited = login(totpUri: "")
        #expect(edited.keepingTotps(of: source) == edited)
    }

    @Test func `new and changed totps are dropped`() {
        let source = login(totpUri: "", extraTotps: ["otpauth://kept", "otpauth://before"])
        let edited = login(totpUri: "otpauth://new",
                           extraTotps: ["otpauth://kept", "otpauth://after", "otpauth://added"])
        #expect(edited.keepingTotps(of: source) == login(totpUri: "", extraTotps: ["otpauth://kept"]))
    }

    @Test func `items without totp are untouched`() {
        var item = login(totpUri: "")
        item.metadata.note = "note"
        #expect(item.keepingTotps(of: nil) == item)
        #expect(item.keepingTotps(of: item) == item)
    }

    @Test func `content prepared for a clone holds no totp and keeps the rest`() throws {
        let source = ItemContent(userId: "user",
                                 shareId: "share",
                                 item: .random(),
                                 contentProtobuf: login(totpUri: "otpauth://old", extraTotps: ["otpauth://extra"]),
                                 simpleLoginNote: nil)
        let sut = source.withoutTotps

        let data = try #require(sut.loginItem)
        #expect(data.totpUri.isEmpty)
        #expect(data.password == "secret")
        #expect(sut.customFields.map(\.type) == [.text])
        #expect(sut.name == "login")
        #expect(sut.item == source.item)
        #expect(sut.userId == "user")
        #expect(sut.shareId == "share")
    }

    @Test func `totps are shown only when allowed`() {
        let source = ItemContent(userId: "user",
                                 shareId: "share",
                                 item: .random(),
                                 contentProtobuf: login(totpUri: "otpauth://old", extraTotps: ["otpauth://extra"]),
                                 simpleLoginNote: nil)

        #expect(source.applyingTotpPolicy(totpAllowed: true).hasTotpUri)
        #expect(source.applyingTotpPolicy(totpAllowed: true).customFields.contains { $0.type == .totp })
        #expect(!source.applyingTotpPolicy(totpAllowed: false).hasTotpUri)
        #expect(!source.applyingTotpPolicy(totpAllowed: false).customFields.contains { $0.type == .totp })
    }

    @Test(arguments: [
        (true, true, TotpEditability.editable),
        (true, false, .editable),
        (false, true, .readOnly),
        (false, false, .hidden)
    ])
    func `totp row editability follows the policy and the stored value`(totpAllowed: Bool,
                                                                         hasValue: Bool,
                                                                         expected: TotpEditability) {
        #expect(TotpEditability(totpAllowed: totpAllowed, hasValue: hasValue) == expected)
    }

    @Test func `totp custom fields cannot be created when the policy forbids them`() {
        #expect(CustomFieldType.creatableTypes(totpAllowed: true) == CustomFieldType.allCases)
        #expect(CustomFieldType.creatableTypes(totpAllowed: false) == [.text, .hidden, .timestamp])
    }
}

private extension TotpPolicyTests {
    var text: ProtonPassItemV1_ExtraField {
        var field = ProtonPassItemV1_ExtraField()
        field.fieldName = "text"
        field.text.content = "value"
        return field
    }

    func totp(_ uri: String) -> ProtonPassItemV1_ExtraField {
        var field = ProtonPassItemV1_ExtraField()
        field.fieldName = "totp"
        field.totp.totpUri = uri
        return field
    }

    var mixedFields: [ProtonPassItemV1_ExtraField] {
        [totp("otpauth://field"), text]
    }

    var section: ProtonPassItemV1_CustomSection {
        var section = ProtonPassItemV1_CustomSection()
        section.sectionName = "section"
        section.sectionFields = mixedFields
        return section
    }

    func login(totpUri: String, extraTotps: [String] = []) -> ItemContentProtobuf {
        var item = ItemContentProtobuf()
        item.metadata.name = "login"
        item.content.login.password = "secret"
        item.content.login.totpUri = totpUri
        item.extraFields = extraTotps.map(totp) + [text]
        return item
    }

    var custom: ItemContentProtobuf {
        var item = ItemContentProtobuf()
        item.content.custom.sections = [section]
        item.extraFields = mixedFields
        return item
    }

    var sshKey: ItemContentProtobuf {
        var item = ItemContentProtobuf()
        item.content.sshKey.sections = [section]
        item.extraFields = mixedFields
        return item
    }

    var wifi: ItemContentProtobuf {
        var item = ItemContentProtobuf()
        item.content.wifi.sections = [section]
        item.extraFields = mixedFields
        return item
    }

    var identity: ItemContentProtobuf {
        var item = ItemContentProtobuf()
        item.content.identity.extraPersonalDetails = mixedFields
        item.content.identity.extraAddressDetails = mixedFields
        item.content.identity.extraContactDetails = mixedFields
        item.content.identity.extraWorkDetails = mixedFields
        item.content.identity.extraSections = [section]
        item.extraFields = mixedFields
        return item
    }
}
