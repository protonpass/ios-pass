//
// Organization+Mock.swift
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

import Entities

public extension Organization.Settings {
    static func mock(shareMode: Organization.ShareMode = .restricted,
                     itemShareMode: Organization.ItemShareMode = .enabled,
                     publicLinkMode: Organization.PublicLinkMode = .enabled,
                     forceLockSeconds: Int = 100,
                     exportMode: Organization.ExportMode = .admins,
                     passwordPolicy: PasswordPolicy? = .default,
                     vaultCreateMode: Organization.VaultCreateMode? = .allowed,
                     aliasCreateMode: Organization.AliasCreateMode? = .allowedForAllMembers,
                     canStorePasskey: Organization.CanStorePasskeyMode? = .allowed,
                     canStoreTotp: Organization.CanStoreTotpMode? = .allowed)
        -> Organization.Settings {
        .init(shareMode: shareMode,
              itemShareMode: itemShareMode,
              publicLinkMode: publicLinkMode,
              forceLockSeconds: forceLockSeconds,
              exportMode: exportMode,
              passwordPolicy: passwordPolicy,
              vaultCreateMode: vaultCreateMode,
              aliasCreateMode: aliasCreateMode,
              canStorePasskey: canStorePasskey,
              canStoreTotp: canStoreTotp)
    }
}

public extension Organization {
    static func mock(canUpdate: Bool = true, settings: Settings? = .mock()) -> Organization {
        .init(canUpdate: canUpdate, settings: settings)
    }
}
