//
// AccessEntity.swift
// Proton Pass - Created on 04/05/2023.
// Copyright (c) 2023 Proton Technologies AG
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

import CoreData
import Entities

@objc(AccessEntity)
final class AccessEntity: NSManagedObject {}

extension AccessEntity: Identifiable {}

extension AccessEntity {
    @nonobjc
    class func fetchRequest() -> NSFetchRequest<AccessEntity> {
        NSFetchRequest<AccessEntity>(entityName: "AccessEntity")
    }

    @NSManaged var displayName: String
    @NSManaged var hideUpgrade: Bool
    @NSManaged var internalName: String
    @NSManaged var type: String
    @NSManaged var userID: String

    // All limits are -1 by default (unlimited)
    @NSManaged var aliasLimit: Int64
    @NSManaged var totpLimit: Int64
    @NSManaged var trialEnd: Int64
    @NSManaged var vaultLimit: Int64

    @NSManaged var monitorProtonAddress: Bool
    @NSManaged var monitorAliases: Bool
    @NSManaged var pendingInvites: Int64
    @NSManaged var waitingNewUserInvites: Int64
    @NSManaged var minVersionUpgrade: String

    @NSManaged var defaultShareID: String?
    @NSManaged var aliasSyncEnabled: Bool
    @NSManaged var pendingAliasToSync: Int64
    @NSManaged var manageAlias: Bool

    @NSManaged var storageAllowed: Bool
    @NSManaged var storageUsed: Int64
    @NSManaged var storageQuota: Int64
    @NSManaged var folderAllowed: Bool
    @NSManaged var folderMaxCount: Int64
    @NSManaged var folderMaxChildren: Int64
    @NSManaged var folderMaxDepth: Int64

    @NSManaged var storageMaxFileSize: Int64

    @NSManaged var customFields: Bool
    @NSManaged var itemHistory: Bool
    @NSManaged var itemSharing: Bool
    @NSManaged var folderSharing: Bool
    @NSManaged var publicLinkCreationAllowed: Bool

    @NSManaged var monitorInactive2FA: Bool
    @NSManaged var monitorDarkWeb: Bool
    @NSManaged var monitorMaxCustomEmails: Int64
    @NSManaged var monitorCompromisedPasswords: Bool
    @NSManaged var monitorDeduplication: Bool
    @NSManaged var monitorReusedPasswords: NSNumber?

    @NSManaged var b2bUpsell: Bool
    @NSManaged var manageSubscription: Bool

    @NSManaged var organizationPolicies: Bool
    @NSManaged var organizationActivityLog: Bool
    @NSManaged var organizationUserReports: Bool
}

extension AccessEntity {
    func toUserAccess() -> UserAccess {
        let plan = Plan(type: type,
                        internalName: internalName,
                        displayName: displayName,
                        hideUpgrade: hideUpgrade,
                        manageSubscription: manageSubscription,
                        manageAlias: manageAlias,
                        trialEnd: trialEnd == -1 ? nil : Int(trialEnd),
                        vaultLimit: vaultLimit == -1 ? nil : Int(vaultLimit),
                        aliasLimit: aliasLimit == -1 ? nil : Int(aliasLimit),
                        totpLimit: totpLimit == -1 ? nil : Int(totpLimit),
                        storageAllowed: storageAllowed,
                        storageMaxFileSize: Int(storageMaxFileSize),
                        storageUsed: Int(storageUsed),
                        storageQuota: Int(storageQuota),
                        folderAllowed: folderAllowed,
                        folderMaxCount: folderMaxCount == -1 ? nil : Int(folderMaxCount),
                        folderMaxChildren: folderMaxChildren == -1 ? nil : Int(folderMaxChildren),
                        folderMaxDepth: folderMaxDepth == -1 ? nil : Int(folderMaxDepth),
                        customFields: customFields,
                        itemHistory: itemHistory,
                        itemSharing: itemSharing,
                        folderSharing: folderSharing,
                        publicLinkCreationAllowed: publicLinkCreationAllowed,
                        monitorInactive2FA: monitorInactive2FA,
                        monitorDarkWeb: monitorDarkWeb,
                        monitorMaxCustomEmails: Int(monitorMaxCustomEmails),
                        monitorCompromisedPasswords: monitorCompromisedPasswords,
                        monitorDeduplication: monitorDeduplication,
                        monitorReusedPasswords: monitorReusedPasswords?.boolValue,
                        b2bUpsell: b2bUpsell,
                        organizationPolicies: organizationPolicies,
                        organizationActivityLog: organizationActivityLog,
                        organizationUserReports: organizationUserReports)

        let userAliasSyncData = UserAliasSyncData(defaultShareID: defaultShareID,
                                                  aliasSyncEnabled: aliasSyncEnabled,
                                                  pendingAliasToSync: Int(pendingAliasToSync))
        let access = Access(plan: plan,
                            monitor: .init(protonAddress: monitorProtonAddress, aliases: monitorAliases),
                            pendingInvites: Int(pendingInvites),
                            waitingNewUserInvites: Int(waitingNewUserInvites),
                            minVersionUpgrade: minVersionUpgrade.nilIfEmpty,
                            userData: userAliasSyncData)
        return .init(userId: userID, access: access)
    }

    func hydrate(from userAccess: UserAccess) {
        let access = userAccess.access
        let plan = userAccess.access.plan
        let monitor = userAccess.access.monitor
        let userData = access.userData
        displayName = plan.displayName
        internalName = plan.internalName
        hideUpgrade = plan.hideUpgrade
        folderAllowed = plan.folderAllowed
        type = plan.type
        userID = userAccess.userId
        aliasLimit = Int64(plan.aliasLimit ?? -1)
        totpLimit = Int64(plan.totpLimit ?? -1)
        trialEnd = Int64(plan.trialEnd ?? -1)
        vaultLimit = Int64(plan.vaultLimit ?? -1)
        manageAlias = plan.manageAlias
        monitorProtonAddress = monitor.protonAddress
        monitorAliases = monitor.aliases
        pendingInvites = Int64(access.pendingInvites)
        waitingNewUserInvites = Int64(access.waitingNewUserInvites)
        minVersionUpgrade = access.minVersionUpgrade ?? ""

        defaultShareID = userData.defaultShareID
        aliasSyncEnabled = userData.aliasSyncEnabled
        pendingAliasToSync = Int64(userData.pendingAliasToSync)

        storageAllowed = plan.storageAllowed
        storageUsed = Int64(plan.storageUsed)
        storageQuota = Int64(plan.storageQuota)
        folderMaxCount = Int64(plan.folderMaxCount ?? -1)
        folderMaxDepth = Int64(plan.folderMaxDepth ?? -1)
        folderMaxChildren = Int64(plan.folderMaxChildren ?? -1)

        storageMaxFileSize = Int64(plan.storageMaxFileSize)

        customFields = plan.customFields
        itemHistory = plan.itemHistory
        itemSharing = plan.itemSharing
        folderSharing = plan.folderSharing
        publicLinkCreationAllowed = plan.publicLinkCreationAllowed

        monitorInactive2FA = plan.monitorInactive2FA
        monitorDarkWeb = plan.monitorDarkWeb
        monitorMaxCustomEmails = Int64(plan.monitorMaxCustomEmails)
        monitorCompromisedPasswords = plan.monitorCompromisedPasswords
        monitorDeduplication = plan.monitorDeduplication
        monitorReusedPasswords = plan.monitorReusedPasswords.map(NSNumber.init(value:))
        b2bUpsell = plan.b2bUpsell
        manageSubscription = plan.manageSubscription
        organizationPolicies = plan.organizationPolicies
        organizationActivityLog = plan.organizationActivityLog
        organizationUserReports = plan.organizationUserReports
    }
}
