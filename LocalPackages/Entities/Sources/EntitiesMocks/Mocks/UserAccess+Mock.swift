//
// UserAccess+Mock.swift
// Proton Pass - Created on 17/12/2024.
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

import Entities

public extension Plan {
    static func mock(
        type: String = "plus",
        internalName: String = "internal_mock_plan",
        displayName: String = "Mock Plan",
        hideUpgrade: Bool = false,
        manageSubscription: Bool = true,
        manageAlias: Bool = true,
        trialEnd: Int? = 0,
        vaultLimit: Int? = 100,
        aliasLimit: Int? = 50,
        totpLimit: Int? = 10,
        storageAllowed: Bool = false,
        storageMaxFileSize: Int = 100,
        storageUsed: Int = 100,
        storageQuota: Int = 200,
        folderAllowed: Bool = false,
        folderMaxCount: Int =  5,
        folderMaxChildren: Int = 10,
        folderMaxDepth: Int = 10,
        customFields: Bool = true,
        itemHistory: Bool = true,
        itemSharing: Bool = true,
        folderSharing: Bool = false,
        publicLinkCreationAllowed: Bool = true,
        monitorInactive2FA: Bool = true,
        monitorDarkWeb: Bool = true,
        monitorMaxCustomEmails: Int = 10,
        monitorCompromisedPasswords: Bool = true,
        monitorDeduplication: Bool = true,
        // swiftlint:disable:next discouraged_optional_boolean
        monitorReusedPasswords: Bool? = nil,
        b2bUpsell: Bool = false,
        organizationPolicies: Bool = false,
        organizationActivityLog: Bool = false,
        organizationUserReports: Bool = false
    ) -> Plan {
        Plan(
            type: type,
            internalName: internalName,
            displayName: displayName,
            hideUpgrade: hideUpgrade,
            manageSubscription: manageSubscription,
            manageAlias: manageAlias,
            trialEnd: trialEnd,
            vaultLimit: vaultLimit,
            aliasLimit: aliasLimit,
            totpLimit: totpLimit,
            storageAllowed: storageAllowed,
            storageMaxFileSize: storageMaxFileSize,
            storageUsed: storageUsed,
            storageQuota: storageQuota,
            folderAllowed: folderAllowed,
            folderMaxCount: folderMaxCount,
            folderMaxChildren: folderMaxChildren,
            folderMaxDepth: folderMaxDepth,
            customFields: customFields,
            itemHistory: itemHistory,
            itemSharing: itemSharing,
            folderSharing: folderSharing,
            publicLinkCreationAllowed: publicLinkCreationAllowed,
            monitorInactive2FA: monitorInactive2FA,
            monitorDarkWeb: monitorDarkWeb,
            monitorMaxCustomEmails: monitorMaxCustomEmails,
            monitorCompromisedPasswords: monitorCompromisedPasswords,
            monitorDeduplication: monitorDeduplication,
            monitorReusedPasswords: monitorReusedPasswords,
            b2bUpsell: b2bUpsell,
            organizationPolicies: organizationPolicies,
            organizationActivityLog: organizationActivityLog,
            organizationUserReports: organizationUserReports
        )
    }

    static let mockFreePlan: Plan = .mock(type: "free")
}

public extension UserAliasSyncData {
    static func mock(
        defaultShareID: String? = "mockShareID",
        aliasSyncEnabled: Bool = true,
        pendingAliasToSync: Int = 5
    ) -> UserAliasSyncData {
        UserAliasSyncData(
            defaultShareID: defaultShareID,
            aliasSyncEnabled: aliasSyncEnabled,
            pendingAliasToSync: pendingAliasToSync
        )
    }
}

public extension Access.Monitor {
    static func mock(
        protonAddress: Bool = true,
        aliases: Bool = true
    ) -> Access.Monitor {
        Access.Monitor(
            protonAddress: protonAddress,
            aliases: aliases
        )
    }
}

public extension Access {
    static func mock(
        plan: Plan = .mock(),
        monitor: Monitor = .mock(),
        pendingInvites: Int = 2,
        waitingNewUserInvites: Int = 3,
        minVersionUpgrade: String? = "1.0.0",
        userData: UserAliasSyncData = .mock()
    ) -> Access {
        Access(
            plan: plan,
            monitor: monitor,
            pendingInvites: pendingInvites,
            waitingNewUserInvites: waitingNewUserInvites,
            minVersionUpgrade: minVersionUpgrade,
            userData: userData
        )
    }
}

public extension UserAccess {
    static func mock(
        userId: String = "mockUserID",
        access: Access = .mock()
    ) -> UserAccess {
        UserAccess(
            userId: userId,
            access: access
        )
    }
}
