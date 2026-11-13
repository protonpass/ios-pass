// Generated using Sourcery 2.3.0 — https://github.com/krzysztofzablocki/Sourcery
// DO NOT EDIT
// Proton Pass.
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

import Client
import Entities
import Foundation

public final class RemoteAliasDatasourceProtocolMock: @unchecked Sendable, RemoteAliasDatasourceProtocol {

    public init() {}

    // MARK: - getAliasOptions
    public var getAliasOptionsUserIdShareIdThrowableError1: Error?
    public var closureGetAliasOptions: () -> () = {}
    public var invokedGetAliasOptionsfunction = false
    public var invokedGetAliasOptionsCount = 0
    public var invokedGetAliasOptionsParameters: (userId: String, shareId: String)?
    public var invokedGetAliasOptionsParametersList = [(userId: String, shareId: String)]()
    public nonisolated(unsafe) var stubbedGetAliasOptionsResult: AliasOptions!

    public func getAliasOptions(userId: String, shareId: String) async throws -> AliasOptions {
        invokedGetAliasOptionsfunction = true
        invokedGetAliasOptionsCount += 1
        invokedGetAliasOptionsParameters = (userId, shareId)
        if let error = getAliasOptionsUserIdShareIdThrowableError1 {
            throw error
        }
        closureGetAliasOptions()
        return stubbedGetAliasOptionsResult
    }
    // MARK: - getAliasDetailsUserIdShareIdItemId
    public var getAliasDetailsUserIdShareIdItemIdThrowableError2: Error?
    public var closureGetAliasDetailsUserIdShareIdItemIdAsync2: () -> () = {}
    public var invokedGetAliasDetailsUserIdShareIdItemIdAsync2 = false
    public var invokedGetAliasDetailsUserIdShareIdItemIdAsyncCount2 = 0
    public var invokedGetAliasDetailsUserIdShareIdItemIdAsyncParameters2: (userId: String, shareId: String, itemId: String)?
    public var invokedGetAliasDetailsUserIdShareIdItemIdAsyncParametersList2 = [(userId: String, shareId: String, itemId: String)]()
    public var stubbedGetAliasDetailsUserIdShareIdItemIdAsyncResult2: Alias!

    public func getAliasDetails(userId: String, shareId: String, itemId: String) async throws -> Alias {
        invokedGetAliasDetailsUserIdShareIdItemIdAsync2 = true
        invokedGetAliasDetailsUserIdShareIdItemIdAsyncCount2 += 1
        invokedGetAliasDetailsUserIdShareIdItemIdAsyncParameters2 = (userId, shareId, itemId)
        if let error = getAliasDetailsUserIdShareIdItemIdThrowableError2 {
            throw error
        }
        closureGetAliasDetailsUserIdShareIdItemIdAsync2()
        return stubbedGetAliasDetailsUserIdShareIdItemIdAsyncResult2
    }
    // MARK: - getAliasDetailsUserIdItems
    public var getAliasDetailsUserIdItemsThrowableError3: Error?
    public var closureGetAliasDetailsUserIdItemsAsync3: () -> () = {}
    public var invokedGetAliasDetailsUserIdItemsAsync3 = false
    public var invokedGetAliasDetailsUserIdItemsAsyncCount3 = 0
    public var invokedGetAliasDetailsUserIdItemsAsyncParameters3: (userId: String, items: [any ItemIdentifiable])?
    public var invokedGetAliasDetailsUserIdItemsAsyncParametersList3 = [(userId: String, items: [any ItemIdentifiable])]()
    public var stubbedGetAliasDetailsUserIdItemsAsyncResult3: [Alias]!

    public func getAliasDetails(userId: String, items: [any ItemIdentifiable]) async throws -> [Alias] {
        invokedGetAliasDetailsUserIdItemsAsync3 = true
        invokedGetAliasDetailsUserIdItemsAsyncCount3 += 1
        invokedGetAliasDetailsUserIdItemsAsyncParameters3 = (userId, items)
        if let error = getAliasDetailsUserIdItemsThrowableError3 {
            throw error
        }
        closureGetAliasDetailsUserIdItemsAsync3()
        return stubbedGetAliasDetailsUserIdItemsAsyncResult3
    }
    // MARK: - changeMailboxes
    public var changeMailboxesUserIdShareIdItemIdMailboxIDsThrowableError4: Error?
    public var closureChangeMailboxes: () -> () = {}
    public var invokedChangeMailboxesfunction = false
    public var invokedChangeMailboxesCount = 0
    public var invokedChangeMailboxesParameters: (userId: String, shareId: String, itemId: String, mailboxIDs: [Int])?
    public var invokedChangeMailboxesParametersList = [(userId: String, shareId: String, itemId: String, mailboxIDs: [Int])]()
    public nonisolated(unsafe) var stubbedChangeMailboxesResult: Alias!

    public func changeMailboxes(userId: String, shareId: String, itemId: String, mailboxIDs: [Int]) async throws -> Alias {
        invokedChangeMailboxesfunction = true
        invokedChangeMailboxesCount += 1
        invokedChangeMailboxesParameters = (userId, shareId, itemId, mailboxIDs)
        if let error = changeMailboxesUserIdShareIdItemIdMailboxIDsThrowableError4 {
            throw error
        }
        closureChangeMailboxes()
        return stubbedChangeMailboxesResult
    }
    // MARK: - getAliasSyncStatus
    public var getAliasSyncStatusUserIdThrowableError5: Error?
    public var closureGetAliasSyncStatus: () -> () = {}
    public var invokedGetAliasSyncStatusfunction = false
    public var invokedGetAliasSyncStatusCount = 0
    public var invokedGetAliasSyncStatusParameters: (userId: String, Void)?
    public var invokedGetAliasSyncStatusParametersList = [(userId: String, Void)]()
    public nonisolated(unsafe) var stubbedGetAliasSyncStatusResult: AliasSyncStatus!

    public func getAliasSyncStatus(userId: String) async throws -> AliasSyncStatus {
        invokedGetAliasSyncStatusfunction = true
        invokedGetAliasSyncStatusCount += 1
        invokedGetAliasSyncStatusParameters = (userId, ())
        if let error = getAliasSyncStatusUserIdThrowableError5 {
            throw error
        }
        closureGetAliasSyncStatus()
        return stubbedGetAliasSyncStatusResult
    }
    // MARK: - enableSlAliasSync
    public var enableSlAliasSyncUserIdDefaultShareIDThrowableError6: Error?
    public var closureEnableSlAliasSync: () -> () = {}
    public var invokedEnableSlAliasSyncfunction = false
    public var invokedEnableSlAliasSyncCount = 0
    public var invokedEnableSlAliasSyncParameters: (userId: String, defaultShareID: String?)?
    public var invokedEnableSlAliasSyncParametersList = [(userId: String, defaultShareID: String?)]()

    public func enableSlAliasSync(userId: String, defaultShareID: String?) async throws {
        invokedEnableSlAliasSyncfunction = true
        invokedEnableSlAliasSyncCount += 1
        invokedEnableSlAliasSyncParameters = (userId, defaultShareID)
        if let error = enableSlAliasSyncUserIdDefaultShareIDThrowableError6 {
            throw error
        }
        closureEnableSlAliasSync()
    }
    // MARK: - updateSlAliasName
    public var updateSlAliasNameUserIdShareIdItemIdNameThrowableError7: Error?
    public var closureUpdateSlAliasName: () -> () = {}
    public var invokedUpdateSlAliasNamefunction = false
    public var invokedUpdateSlAliasNameCount = 0
    public var invokedUpdateSlAliasNameParameters: (userId: String, shareId: String, itemId: String, name: String?)?
    public var invokedUpdateSlAliasNameParametersList = [(userId: String, shareId: String, itemId: String, name: String?)]()

    public func updateSlAliasName(userId: String, shareId: String, itemId: String, name: String?) async throws {
        invokedUpdateSlAliasNamefunction = true
        invokedUpdateSlAliasNameCount += 1
        invokedUpdateSlAliasNameParameters = (userId, shareId, itemId, name)
        if let error = updateSlAliasNameUserIdShareIdItemIdNameThrowableError7 {
            throw error
        }
        closureUpdateSlAliasName()
    }
    // MARK: - updateSlAliasNote
    public var updateSlAliasNoteUserIdShareIdItemIdNoteThrowableError8: Error?
    public var closureUpdateSlAliasNote: () -> () = {}
    public var invokedUpdateSlAliasNotefunction = false
    public var invokedUpdateSlAliasNoteCount = 0
    public var invokedUpdateSlAliasNoteParameters: (userId: String, shareId: String, itemId: String, note: String?)?
    public var invokedUpdateSlAliasNoteParametersList = [(userId: String, shareId: String, itemId: String, note: String?)]()

    public func updateSlAliasNote(userId: String, shareId: String, itemId: String, note: String?) async throws {
        invokedUpdateSlAliasNotefunction = true
        invokedUpdateSlAliasNoteCount += 1
        invokedUpdateSlAliasNoteParameters = (userId, shareId, itemId, note)
        if let error = updateSlAliasNoteUserIdShareIdItemIdNoteThrowableError8 {
            throw error
        }
        closureUpdateSlAliasNote()
    }
    // MARK: - getPendingAliasesToSync
    public var getPendingAliasesToSyncUserIdSincePageSizeThrowableError9: Error?
    public var closureGetPendingAliasesToSync: () -> () = {}
    public var invokedGetPendingAliasesToSyncfunction = false
    public var invokedGetPendingAliasesToSyncCount = 0
    public var invokedGetPendingAliasesToSyncParameters: (userId: String, since: String?, pageSize: Int)?
    public var invokedGetPendingAliasesToSyncParametersList = [(userId: String, since: String?, pageSize: Int)]()
    public nonisolated(unsafe) var stubbedGetPendingAliasesToSyncResult: PaginatedPendingAliases!

    public func getPendingAliasesToSync(userId: String, since: String?, pageSize: Int) async throws -> PaginatedPendingAliases {
        invokedGetPendingAliasesToSyncfunction = true
        invokedGetPendingAliasesToSyncCount += 1
        invokedGetPendingAliasesToSyncParameters = (userId, since, pageSize)
        if let error = getPendingAliasesToSyncUserIdSincePageSizeThrowableError9 {
            throw error
        }
        closureGetPendingAliasesToSync()
        return stubbedGetPendingAliasesToSyncResult
    }
    // MARK: - getAliasSettings
    public var getAliasSettingsUserIdThrowableError10: Error?
    public var closureGetAliasSettings: () -> () = {}
    public var invokedGetAliasSettingsfunction = false
    public var invokedGetAliasSettingsCount = 0
    public var invokedGetAliasSettingsParameters: (userId: String, Void)?
    public var invokedGetAliasSettingsParametersList = [(userId: String, Void)]()
    public nonisolated(unsafe) var stubbedGetAliasSettingsResult: AliasSettings!

    public func getAliasSettings(userId: String) async throws -> AliasSettings {
        invokedGetAliasSettingsfunction = true
        invokedGetAliasSettingsCount += 1
        invokedGetAliasSettingsParameters = (userId, ())
        if let error = getAliasSettingsUserIdThrowableError10 {
            throw error
        }
        closureGetAliasSettings()
        return stubbedGetAliasSettingsResult
    }
    // MARK: - updateAliasDefaultDomain
    public var updateAliasDefaultDomainUserIdRequestThrowableError11: Error?
    public var closureUpdateAliasDefaultDomain: () -> () = {}
    public var invokedUpdateAliasDefaultDomainfunction = false
    public var invokedUpdateAliasDefaultDomainCount = 0
    public var invokedUpdateAliasDefaultDomainParameters: (userId: String, request: UpdateAliasDomainRequest)?
    public var invokedUpdateAliasDefaultDomainParametersList = [(userId: String, request: UpdateAliasDomainRequest)]()
    public nonisolated(unsafe) var stubbedUpdateAliasDefaultDomainResult: AliasSettings!

    public func updateAliasDefaultDomain(userId: String, request: UpdateAliasDomainRequest) async throws -> AliasSettings {
        invokedUpdateAliasDefaultDomainfunction = true
        invokedUpdateAliasDefaultDomainCount += 1
        invokedUpdateAliasDefaultDomainParameters = (userId, request)
        if let error = updateAliasDefaultDomainUserIdRequestThrowableError11 {
            throw error
        }
        closureUpdateAliasDefaultDomain()
        return stubbedUpdateAliasDefaultDomainResult
    }
    // MARK: - updateAliasDefaultMailbox
    public var updateAliasDefaultMailboxUserIdRequestThrowableError12: Error?
    public var closureUpdateAliasDefaultMailbox: () -> () = {}
    public var invokedUpdateAliasDefaultMailboxfunction = false
    public var invokedUpdateAliasDefaultMailboxCount = 0
    public var invokedUpdateAliasDefaultMailboxParameters: (userId: String, request: UpdateAliasMailboxRequest)?
    public var invokedUpdateAliasDefaultMailboxParametersList = [(userId: String, request: UpdateAliasMailboxRequest)]()
    public nonisolated(unsafe) var stubbedUpdateAliasDefaultMailboxResult: AliasSettings!

    public func updateAliasDefaultMailbox(userId: String, request: UpdateAliasMailboxRequest) async throws -> AliasSettings {
        invokedUpdateAliasDefaultMailboxfunction = true
        invokedUpdateAliasDefaultMailboxCount += 1
        invokedUpdateAliasDefaultMailboxParameters = (userId, request)
        if let error = updateAliasDefaultMailboxUserIdRequestThrowableError12 {
            throw error
        }
        closureUpdateAliasDefaultMailbox()
        return stubbedUpdateAliasDefaultMailboxResult
    }
    // MARK: - getAllAliasDomains
    public var getAllAliasDomainsUserIdThrowableError13: Error?
    public var closureGetAllAliasDomains: () -> () = {}
    public var invokedGetAllAliasDomainsfunction = false
    public var invokedGetAllAliasDomainsCount = 0
    public var invokedGetAllAliasDomainsParameters: (userId: String, Void)?
    public var invokedGetAllAliasDomainsParametersList = [(userId: String, Void)]()
    public nonisolated(unsafe) var stubbedGetAllAliasDomainsResult: [Domain]!

    public func getAllAliasDomains(userId: String) async throws -> [Domain] {
        invokedGetAllAliasDomainsfunction = true
        invokedGetAllAliasDomainsCount += 1
        invokedGetAllAliasDomainsParameters = (userId, ())
        if let error = getAllAliasDomainsUserIdThrowableError13 {
            throw error
        }
        closureGetAllAliasDomains()
        return stubbedGetAllAliasDomainsResult
    }
    // MARK: - getAllAliasMailboxes
    public var getAllAliasMailboxesUserIdThrowableError14: Error?
    public var closureGetAllAliasMailboxes: () -> () = {}
    public var invokedGetAllAliasMailboxesfunction = false
    public var invokedGetAllAliasMailboxesCount = 0
    public var invokedGetAllAliasMailboxesParameters: (userId: String, Void)?
    public var invokedGetAllAliasMailboxesParametersList = [(userId: String, Void)]()
    public nonisolated(unsafe) var stubbedGetAllAliasMailboxesResult: [Mailbox]!

    public func getAllAliasMailboxes(userId: String) async throws -> [Mailbox] {
        invokedGetAllAliasMailboxesfunction = true
        invokedGetAllAliasMailboxesCount += 1
        invokedGetAllAliasMailboxesParameters = (userId, ())
        if let error = getAllAliasMailboxesUserIdThrowableError14 {
            throw error
        }
        closureGetAllAliasMailboxes()
        return stubbedGetAllAliasMailboxesResult
    }
    // MARK: - createMailbox
    public var createMailboxUserIdRequestThrowableError15: Error?
    public var closureCreateMailbox: () -> () = {}
    public var invokedCreateMailboxfunction = false
    public var invokedCreateMailboxCount = 0
    public var invokedCreateMailboxParameters: (userId: String, request: CreateMailboxRequest)?
    public var invokedCreateMailboxParametersList = [(userId: String, request: CreateMailboxRequest)]()
    public nonisolated(unsafe) var stubbedCreateMailboxResult: Mailbox!

    public func createMailbox(userId: String, request: CreateMailboxRequest) async throws -> Mailbox {
        invokedCreateMailboxfunction = true
        invokedCreateMailboxCount += 1
        invokedCreateMailboxParameters = (userId, request)
        if let error = createMailboxUserIdRequestThrowableError15 {
            throw error
        }
        closureCreateMailbox()
        return stubbedCreateMailboxResult
    }
    // MARK: - deleteMailbox
    public var deleteMailboxUserIdMailboxIDTransferMailboxIdThrowableError16: Error?
    public var closureDeleteMailbox: () -> () = {}
    public var invokedDeleteMailboxfunction = false
    public var invokedDeleteMailboxCount = 0
    public var invokedDeleteMailboxParameters: (userId: String, mailboxID: Int, transferMailboxId: Int?)?
    public var invokedDeleteMailboxParametersList = [(userId: String, mailboxID: Int, transferMailboxId: Int?)]()

    public func deleteMailbox(userId: String, mailboxID: Int, transferMailboxId: Int?) async throws {
        invokedDeleteMailboxfunction = true
        invokedDeleteMailboxCount += 1
        invokedDeleteMailboxParameters = (userId, mailboxID, transferMailboxId)
        if let error = deleteMailboxUserIdMailboxIDTransferMailboxIdThrowableError16 {
            throw error
        }
        closureDeleteMailbox()
    }
    // MARK: - verifyMailbox
    public var verifyMailboxUserIdMailboxIDRequestThrowableError17: Error?
    public var closureVerifyMailbox: () -> () = {}
    public var invokedVerifyMailboxfunction = false
    public var invokedVerifyMailboxCount = 0
    public var invokedVerifyMailboxParameters: (userId: String, mailboxID: Int, request: VerifyMailboxRequest)?
    public var invokedVerifyMailboxParametersList = [(userId: String, mailboxID: Int, request: VerifyMailboxRequest)]()
    public nonisolated(unsafe) var stubbedVerifyMailboxResult: Mailbox!

    public func verifyMailbox(userId: String, mailboxID: Int, request: VerifyMailboxRequest) async throws -> Mailbox {
        invokedVerifyMailboxfunction = true
        invokedVerifyMailboxCount += 1
        invokedVerifyMailboxParameters = (userId, mailboxID, request)
        if let error = verifyMailboxUserIdMailboxIDRequestThrowableError17 {
            throw error
        }
        closureVerifyMailbox()
        return stubbedVerifyMailboxResult
    }
    // MARK: - resendMailboxVerificationEmail
    public var resendMailboxVerificationEmailUserIdMailboxIDThrowableError18: Error?
    public var closureResendMailboxVerificationEmail: () -> () = {}
    public var invokedResendMailboxVerificationEmailfunction = false
    public var invokedResendMailboxVerificationEmailCount = 0
    public var invokedResendMailboxVerificationEmailParameters: (userId: String, mailboxID: Int)?
    public var invokedResendMailboxVerificationEmailParametersList = [(userId: String, mailboxID: Int)]()
    public nonisolated(unsafe) var stubbedResendMailboxVerificationEmailResult: Mailbox!

    public func resendMailboxVerificationEmail(userId: String, mailboxID: Int) async throws -> Mailbox {
        invokedResendMailboxVerificationEmailfunction = true
        invokedResendMailboxVerificationEmailCount += 1
        invokedResendMailboxVerificationEmailParameters = (userId, mailboxID)
        if let error = resendMailboxVerificationEmailUserIdMailboxIDThrowableError18 {
            throw error
        }
        closureResendMailboxVerificationEmail()
        return stubbedResendMailboxVerificationEmailResult
    }
    // MARK: - changeMailboxEmail
    public var changeMailboxEmailUserIdMailboxIdNewEmailThrowableError19: Error?
    public var closureChangeMailboxEmail: () -> () = {}
    public var invokedChangeMailboxEmailfunction = false
    public var invokedChangeMailboxEmailCount = 0
    public var invokedChangeMailboxEmailParameters: (userId: String, mailboxId: Int, newEmail: String)?
    public var invokedChangeMailboxEmailParametersList = [(userId: String, mailboxId: Int, newEmail: String)]()
    public nonisolated(unsafe) var stubbedChangeMailboxEmailResult: Mailbox!

    public func changeMailboxEmail(userId: String, mailboxId: Int, newEmail: String) async throws -> Mailbox {
        invokedChangeMailboxEmailfunction = true
        invokedChangeMailboxEmailCount += 1
        invokedChangeMailboxEmailParameters = (userId, mailboxId, newEmail)
        if let error = changeMailboxEmailUserIdMailboxIdNewEmailThrowableError19 {
            throw error
        }
        closureChangeMailboxEmail()
        return stubbedChangeMailboxEmailResult
    }
    // MARK: - cancelMailboxChange
    public var cancelMailboxChangeUserIdMailboxIdThrowableError20: Error?
    public var closureCancelMailboxChange: () -> () = {}
    public var invokedCancelMailboxChangefunction = false
    public var invokedCancelMailboxChangeCount = 0
    public var invokedCancelMailboxChangeParameters: (userId: String, mailboxId: Int)?
    public var invokedCancelMailboxChangeParametersList = [(userId: String, mailboxId: Int)]()

    public func cancelMailboxChange(userId: String, mailboxId: Int) async throws {
        invokedCancelMailboxChangefunction = true
        invokedCancelMailboxChangeCount += 1
        invokedCancelMailboxChangeParameters = (userId, mailboxId)
        if let error = cancelMailboxChangeUserIdMailboxIdThrowableError20 {
            throw error
        }
        closureCancelMailboxChange()
    }
    // MARK: - getAliasContacts
    public var getAliasContactsUserIdShareIdItemIdLastContactIdThrowableError21: Error?
    public var closureGetAliasContacts: () -> () = {}
    public var invokedGetAliasContactsfunction = false
    public var invokedGetAliasContactsCount = 0
    public var invokedGetAliasContactsParameters: (userId: String, shareId: String, itemId: String, lastContactId: Int?)?
    public var invokedGetAliasContactsParametersList = [(userId: String, shareId: String, itemId: String, lastContactId: Int?)]()
    public nonisolated(unsafe) var stubbedGetAliasContactsResult: PaginatedAliasContacts!

    public func getAliasContacts(userId: String, shareId: String, itemId: String, lastContactId: Int?) async throws -> PaginatedAliasContacts {
        invokedGetAliasContactsfunction = true
        invokedGetAliasContactsCount += 1
        invokedGetAliasContactsParameters = (userId, shareId, itemId, lastContactId)
        if let error = getAliasContactsUserIdShareIdItemIdLastContactIdThrowableError21 {
            throw error
        }
        closureGetAliasContacts()
        return stubbedGetAliasContactsResult
    }
    // MARK: - createAliasContact
    public var createAliasContactUserIdShareIdItemIdRequestThrowableError22: Error?
    public var closureCreateAliasContact: () -> () = {}
    public var invokedCreateAliasContactfunction = false
    public var invokedCreateAliasContactCount = 0
    public var invokedCreateAliasContactParameters: (userId: String, shareId: String, itemId: String, request: CreateAContactRequest)?
    public var invokedCreateAliasContactParametersList = [(userId: String, shareId: String, itemId: String, request: CreateAContactRequest)]()
    public nonisolated(unsafe) var stubbedCreateAliasContactResult: AliasContactLite!

    public func createAliasContact(userId: String, shareId: String, itemId: String, request: CreateAContactRequest) async throws -> AliasContactLite {
        invokedCreateAliasContactfunction = true
        invokedCreateAliasContactCount += 1
        invokedCreateAliasContactParameters = (userId, shareId, itemId, request)
        if let error = createAliasContactUserIdShareIdItemIdRequestThrowableError22 {
            throw error
        }
        closureCreateAliasContact()
        return stubbedCreateAliasContactResult
    }
    // MARK: - getAliasContactInfos
    public var getAliasContactInfosUserIdShareIdItemIdContactIdThrowableError23: Error?
    public var closureGetAliasContactInfos: () -> () = {}
    public var invokedGetAliasContactInfosfunction = false
    public var invokedGetAliasContactInfosCount = 0
    public var invokedGetAliasContactInfosParameters: (userId: String, shareId: String, itemId: String, contactId: String)?
    public var invokedGetAliasContactInfosParametersList = [(userId: String, shareId: String, itemId: String, contactId: String)]()
    public nonisolated(unsafe) var stubbedGetAliasContactInfosResult: AliasContact!

    public func getAliasContactInfos(userId: String, shareId: String, itemId: String, contactId: String) async throws -> AliasContact {
        invokedGetAliasContactInfosfunction = true
        invokedGetAliasContactInfosCount += 1
        invokedGetAliasContactInfosParameters = (userId, shareId, itemId, contactId)
        if let error = getAliasContactInfosUserIdShareIdItemIdContactIdThrowableError23 {
            throw error
        }
        closureGetAliasContactInfos()
        return stubbedGetAliasContactInfosResult
    }
    // MARK: - updateAliasContact
    public var updateAliasContactUserIdShareIdItemIdContactIdRequestThrowableError24: Error?
    public var closureUpdateAliasContact: () -> () = {}
    public var invokedUpdateAliasContactfunction = false
    public var invokedUpdateAliasContactCount = 0
    public var invokedUpdateAliasContactParameters: (userId: String, shareId: String, itemId: String, contactId: String, request: UpdateContactRequest)?
    public var invokedUpdateAliasContactParametersList = [(userId: String, shareId: String, itemId: String, contactId: String, request: UpdateContactRequest)]()
    public nonisolated(unsafe) var stubbedUpdateAliasContactResult: AliasContactLite!

    public func updateAliasContact(userId: String, shareId: String, itemId: String, contactId: String, request: UpdateContactRequest) async throws -> AliasContactLite {
        invokedUpdateAliasContactfunction = true
        invokedUpdateAliasContactCount += 1
        invokedUpdateAliasContactParameters = (userId, shareId, itemId, contactId, request)
        if let error = updateAliasContactUserIdShareIdItemIdContactIdRequestThrowableError24 {
            throw error
        }
        closureUpdateAliasContact()
        return stubbedUpdateAliasContactResult
    }
    // MARK: - deleteContact
    public var deleteContactUserIdShareIdItemIdContactIdThrowableError25: Error?
    public var closureDeleteContact: () -> () = {}
    public var invokedDeleteContactfunction = false
    public var invokedDeleteContactCount = 0
    public var invokedDeleteContactParameters: (userId: String, shareId: String, itemId: String, contactId: String)?
    public var invokedDeleteContactParametersList = [(userId: String, shareId: String, itemId: String, contactId: String)]()

    public func deleteContact(userId: String, shareId: String, itemId: String, contactId: String) async throws {
        invokedDeleteContactfunction = true
        invokedDeleteContactCount += 1
        invokedDeleteContactParameters = (userId, shareId, itemId, contactId)
        if let error = deleteContactUserIdShareIdItemIdContactIdThrowableError25 {
            throw error
        }
        closureDeleteContact()
    }
}
