//  
// CheckAccessResponseTests.swift
// Proton Pass - Created on 16/10/2023.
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

@testable import Client
import Entities
import Testing

@Suite(.tags(.endpoint))
struct CheckAccessResponseTests {
    @Test func `check access response decodes plan monitor invites and user data`() throws {
        let string = """
{
   "Code": 1000,
   "Access": {
      "Plan": {
         "Type": "free",
         "InternalName": "bundle2022",
         "DisplayName": "Unlimited",
         "ManageSubscription": true,
         "SubscriptionEnd": 1938423242,
         "SubscriptionCycle": 1,
         "SubscriptionRenewal": true,
         "SubscriptionCoupon": "PROMO!@#E!",
         "SubscriptionOffer": "passlaunch",
         "HideUpgrade": true,
         "TrialEnd": 163823923,
         "VaultLimit": 1,
         "AliasLimit": 10,
         "TotpLimit": 3,
         "ManageAlias": false,
         "StorageAllowed": false,
         "StorageMaxFileSize": 102400,
         "StorageUsed": 19384,
         "StorageQuota": 1938400,
         "CliAllowed": true,
         "FolderAllowed": true,
         "FolderMaxCount": 100,
         "FolderMaxChildren": 10,
         "FolderMaxDepth": 5,
         "CustomFields": true,
         "CreditCardType": false,
         "ItemHistory": true,
         "ItemSharing": false,
         "FolderSharing": true,
         "PublicLinkCreationAllowed": false,
         "AutoTypeAllowed": true,
         "SshAgentAllowed": false,
         "OrganizationPolicies": true,
         "OrganizationActivityLog": false,
         "OrganizationUserReports": true,
         "MonitorInactive2FA": false,
         "MonitorDarkWeb": true,
         "MonitorMaxCustomEmails": 10,
         "MonitorCompromisedPasswords": false,
         "MonitorDeduplication": true,
         "MonitorReusedPasswords": false,
         "B2bUpsell": true
      },
      "Monitor": {
         "ProtonAddress": true,
         "Aliases": false
      },
      "PendingInvites": 3,
      "WaitingNewUserInvites": 0,
      "UserData": {
         "DefaultShareID": null,
         "AliasSyncEnabled": false,
         "PendingAliasToSync": 0
      }
   }
}
"""
        let expectedResult =
        CheckAccessResponse(access: Access(plan: .init(type: "free",
                                                       internalName: "bundle2022",
                                                       displayName: "Unlimited",
                                                       hideUpgrade: true,
                                                       manageSubscription: true,
                                                       manageAlias: false,
                                                       trialEnd: 163_823_923,
                                                       vaultLimit: 1,
                                                       aliasLimit: 10,
                                                       totpLimit: 3,
                                                       storageAllowed: false,
                                                       storageMaxFileSize: 102_400,
                                                       storageUsed: 19_384,
                                                       storageQuota: 1_938_400,
                                                       folderAllowed: true,
                                                       folderMaxCount: 100,
                                                       folderMaxChildren: 10,
                                                       folderMaxDepth: 5,
                                                       customFields: true,
                                                       itemHistory: true,
                                                       itemSharing: false,
                                                       folderSharing: true,
                                                       publicLinkCreationAllowed: false,
                                                       monitorInactive2FA: false,
                                                       monitorDarkWeb: true,
                                                       monitorMaxCustomEmails: 10,
                                                       monitorCompromisedPasswords: false,
                                                       monitorDeduplication: true,
                                                       monitorReusedPasswords: false,
                                                       b2bUpsell: true,
                                                       organizationPolicies: true,
                                                       organizationActivityLog: false,
                                                       organizationUserReports: true),
                                           monitor: .init(protonAddress: true, aliases: false),
                                           pendingInvites: 3,
                                           waitingNewUserInvites: 0,
                                           minVersionUpgrade: nil,
                                           userData: UserAliasSyncData.default))

        let sut = try CheckAccessResponse.decode(from: string)

        #expect(sut == expectedResult)

        let plan = sut.access.plan
        #expect(plan.storage.maxFileSizeInBytes == 102_400)
        #expect(plan.monitorFeatures.maxCustomEmails == 10)
    }
}
