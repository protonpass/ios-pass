//
// TotpPolicy.swift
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

import Foundation

/// How the 2FA row of a login behaves under the organization's TOTP policy.
public enum TotpEditability: Sendable, Equatable {
    case editable
    /// An existing TOTP stays visible and removable, but cannot be changed
    case readOnly
    case hidden

    public init(totpAllowed: Bool, hasValue: Bool) {
        self = totpAllowed ? .editable : hasValue ? .readOnly : .hidden
    }
}

public extension CustomFieldType {
    static func creatableTypes(totpAllowed: Bool) -> [CustomFieldType] {
        totpAllowed ? allCases : allCases.filter { $0 != .totp }
    }
}

public extension ItemContentProtobuf {
    /// Drops every TOTP that `source` doesn't already hold, for users whose organization forbids adding TOTPs.
    /// A `nil` source (a new item) drops them all.
    func keepingTotps(of source: ItemContentProtobuf?) -> ItemContentProtobuf {
        var result = self
        if case .login = content.content, !content.login.totpUri.isEmpty {
            // Saving can rewrite an untouched URI, so the source's value is restored rather than compared.
            result.content.login.totpUri = source?.content.login.totpUri ?? ""
        }
        let keptUris = Set(source?.allExtraFields.compactMap(\.totpUri) ?? [])
        result.updateExtraFields { fields in
            fields.removeAll { field in
                guard let totpUri = field.totpUri else { return false }
                return !keptUris.contains(totpUri)
            }
        }
        return result
    }
}

public extension ItemContent {
    /// What a clone starts from when the organization forbids adding TOTPs: a clone is a new item.
    var withoutTotps: ItemContent {
        .init(userId: userId,
              shareId: shareId,
              item: item,
              contentProtobuf: protobuf.keepingTotps(of: nil),
              simpleLoginNote: simpleLoginNote)
    }

    /// What lists and detail pages show: existing TOTPs stay stored but hidden
    /// while the organization disables them.
    func applyingTotpPolicy(totpAllowed: Bool) -> ItemContent {
        totpAllowed ? self : withoutTotps
    }
}

private extension ProtonPassItemV1_ExtraField {
    var totpUri: String? {
        if case let .totp(totp) = content {
            totp.totpUri
        } else {
            nil
        }
    }
}

private extension ItemContentProtobuf {
    var allExtraFields: [ProtonPassItemV1_ExtraField] {
        var copy = self
        var fields = [ProtonPassItemV1_ExtraField]()
        copy.updateExtraFields { fields += $0 }
        return fields
    }

    mutating func updateExtraFields(_ update: (inout [ProtonPassItemV1_ExtraField]) -> Void) {
        func updateSections(_ sections: inout [ProtonPassItemV1_CustomSection]) {
            for index in sections.indices {
                update(&sections[index].sectionFields)
            }
        }

        update(&extraFields)
        switch content.content {
        case .custom:
            updateSections(&content.custom.sections)

        case .sshKey:
            updateSections(&content.sshKey.sections)

        case .wifi:
            updateSections(&content.wifi.sections)

        case .identity:
            update(&content.identity.extraPersonalDetails)
            update(&content.identity.extraAddressDetails)
            update(&content.identity.extraContactDetails)
            update(&content.identity.extraWorkDetails)
            updateSections(&content.identity.extraSections)

        case .alias, .creditCard, .login, .none, .note:
            break
        }
    }
}
