//
// Plan.swift
// Proton Pass - Created on 19/10/2023.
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
//

import Foundation

public struct Plan: Decodable, Hashable, Sendable {
    /// ⚠️ Only reliable to tell free users apart, use entitlements for everything else
    public let type: String

    /// Plan name for telemetry
    public let internalName: String

    /// Human readable plan name
    public let displayName: String

    /// Force hide the upgrade button independently of plan
    /// E.g premium SimpleLogin users
    public let hideUpgrade: Bool

    public let manageSubscription: Bool

    public let trialEnd: Int?
    public let vaultLimit: Int?
    public let aliasLimit: Int?
    public let totpLimit: Int?

    public let manageAlias: Bool

    public let storageAllowed: Bool
    public let storageMaxFileSize: Int
    public let storageUsed: Int
    public let storageQuota: Int
    public let folderAllowed: Bool
    public let folderMaxCount: Int?
    public let folderMaxChildren: Int?
    public let folderMaxDepth: Int?

    public let customFields: Bool
    public let itemHistory: Bool
    public let itemSharing: Bool
    public let folderSharing: Bool
    public let publicLinkCreationAllowed: Bool

    public let monitorInactive2FA: Bool
    public let monitorDarkWeb: Bool
    public let monitorMaxCustomEmails: Int
    public let monitorCompromisedPasswords: Bool
    public let monitorDeduplication: Bool
    // swiftlint:disable discouraged_optional_boolean todo
    // TODO: Make this non optional later
    public let monitorReusedPasswords: Bool?
    // swiftlint:enable discouraged_optional_boolean todo

    public let b2bUpsell: Bool

    public let organizationPolicies: Bool
    public let organizationActivityLog: Bool
    public let organizationUserReports: Bool

    public var isFreeUser: Bool {
        type == "free"
    }

    public var isInTrial: Bool {
        (trialEnd ?? 0) > 0
    }

    public var shouldUpsell: Bool {
        isFreeUser && !hideUpgrade
    }

    public var folderLimits: FolderLimits? {
        guard let folderMaxCount,
              let folderMaxChildren,
              let folderMaxDepth else { return nil }
        return FolderLimits(maxFoldersPerVault: folderMaxCount,
                            maxFoldersPerLayer: folderMaxChildren,
                            maxFolderDepth: folderMaxDepth)
    }

    public var storage: StorageLimits {
        StorageLimits(allowed: storageAllowed,
                      maxFileSizeInBytes: storageMaxFileSize,
                      used: storageUsed,
                      quota: storageQuota)
    }

    public var features: PlanFeatures {
        PlanFeatures(customFields: customFields,
                     itemHistory: itemHistory,
                     itemSharing: itemSharing,
                     folderSharing: folderSharing,
                     publicLinkCreation: publicLinkCreationAllowed)
    }

    public var monitorFeatures: MonitorFeatures {
        MonitorFeatures(inactive2FA: monitorInactive2FA,
                        darkWeb: monitorDarkWeb,
                        maxCustomEmails: monitorMaxCustomEmails,
                        compromisedPasswords: monitorCompromisedPasswords,
                        deduplication: monitorDeduplication)
    }

    public init(type: String,
                internalName: String,
                displayName: String,
                hideUpgrade: Bool,
                manageSubscription: Bool,
                manageAlias: Bool,
                trialEnd: Int? = nil,
                vaultLimit: Int? = nil,
                aliasLimit: Int? = nil,
                totpLimit: Int? = nil,
                storageAllowed: Bool,
                storageMaxFileSize: Int,
                storageUsed: Int,
                storageQuota: Int,
                folderAllowed: Bool,
                folderMaxCount: Int?,
                folderMaxChildren: Int?,
                folderMaxDepth: Int?,
                customFields: Bool,
                itemHistory: Bool,
                itemSharing: Bool,
                folderSharing: Bool,
                publicLinkCreationAllowed: Bool,
                monitorInactive2FA: Bool,
                monitorDarkWeb: Bool,
                monitorMaxCustomEmails: Int,
                monitorCompromisedPasswords: Bool,
                monitorDeduplication: Bool,
                // swiftlint:disable:next discouraged_optional_boolean
                monitorReusedPasswords: Bool? = nil,
                b2bUpsell: Bool,
                organizationPolicies: Bool,
                organizationActivityLog: Bool,
                organizationUserReports: Bool) {
        self.type = type
        self.internalName = internalName
        self.displayName = displayName
        self.hideUpgrade = hideUpgrade
        self.manageSubscription = manageSubscription
        self.trialEnd = trialEnd
        self.vaultLimit = vaultLimit
        self.aliasLimit = aliasLimit
        self.totpLimit = totpLimit
        self.manageAlias = manageAlias
        self.storageAllowed = storageAllowed
        self.storageMaxFileSize = storageMaxFileSize
        self.storageUsed = storageUsed
        self.storageQuota = storageQuota
        self.folderAllowed = folderAllowed
        self.folderMaxCount = folderMaxCount
        self.folderMaxChildren = folderMaxChildren
        self.folderMaxDepth = folderMaxDepth
        self.customFields = customFields
        self.itemHistory = itemHistory
        self.itemSharing = itemSharing
        self.folderSharing = folderSharing
        self.publicLinkCreationAllowed = publicLinkCreationAllowed
        self.monitorInactive2FA = monitorInactive2FA
        self.monitorDarkWeb = monitorDarkWeb
        self.monitorMaxCustomEmails = monitorMaxCustomEmails
        self.monitorCompromisedPasswords = monitorCompromisedPasswords
        self.monitorDeduplication = monitorDeduplication
        self.monitorReusedPasswords = monitorReusedPasswords
        self.b2bUpsell = b2bUpsell
        self.organizationPolicies = organizationPolicies
        self.organizationActivityLog = organizationActivityLog
        self.organizationUserReports = organizationUserReports
    }
}
