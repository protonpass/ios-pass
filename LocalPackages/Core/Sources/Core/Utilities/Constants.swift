//
// Constants.swift
// Proton Pass - Created on 03/07/2022.
// Copyright (c) 2022 Proton Technologies AG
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

public enum Constants {
    public static let teamId = "2SB5Z68H26"
    public static let appGroup = "group.me.proton.pass"
    public static let keychainGroup = "\(teamId).\(appGroup)"
    public static let sortTypeKey = "sortType"
    public static let filterTypeKey = "filterType"
    /// Single-account marker written by older versions, only read to migrate to `incompleteFullSyncUserIds`
    public static let incompleteFullSyncUserId = "incompleteFullSyncUserId"
    public static let incompleteFullSyncUserIds = "incompleteFullSyncUserIds"
    public static let appStoreUrl = "itms-apps://itunes.apple.com/app/id6443490629"

    public static let freeAccountsLimit = 1
    public static let biometricStateKey = "BiometricsPolicyState"
    public static let textAutoFillHistoryLimit = 5

    public enum SignatureContext {
        public static let existingUserSharing = "pass.invite.vault.existing-user"
        public static let organizationKey = "account.key-token.organization"
        public static let newUserSharing = "pass.invite.vault.new-user"
        public static let accountKeyToken = "account.key-token.address"
    }

    public enum PINCode {
        public static let minLength = 4
        public static let maxLength = 100
    }

    public enum Utils {
        public static let prefixAllowedCharacters =
            CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._-")

        public static let defaultPageSize = 100
        public static let batchSize = 500
    }

    public enum Attachment {
        public static let version = 2
        public static let maxFileSizeInBytes = 100 * 1_024 * 1_024 // 100 MB
        public static let maxChunkSizeInBytes = 10 * 1_024 * 1_024 // 10 MB
        public static let rootDirectoryName = "attachment"
        public static var formatter: ByteCountFormatter {
            let formatter = ByteCountFormatter()
            formatter.countStyle = .binary
            // For when byte count is 0, it will be formatted as "0 bytes" instead of "Zero KB"
            formatter.allowsNonnumericFormatting = false
            return formatter
        }
    }

    public enum ContentFormatVersion {
        public static func item(domainMatchingSupported: Bool) -> Int {
            domainMatchingSupported ? 8 : 7
        }

        public static let vault = 1
        public static let folder = 1
    }

    public enum ExtraPassword {
        public static let minLength = 8
        public static let srpBitLength = 2_048
    }

    public enum Sentry {
        public static let sessionId = "sessionUID"
        public static let userId = "userID"
    }

    public enum Database {
        public static let encryptedSlNotePlaceholder = "NULL"
        public static let fetchBatchSize = 200
    }

    public enum FolderDefaultLimits {
        public static let maxFoldersPerVault = 100
        public static let maxFoldersPerLayer = 10
        public static let maxFolderDepth = 5
    }

    public enum Report {
        public static let minCharCount = 10
        public static let maxCharCount = 4_000
        public static let maxFileSizeInMb = 70
        public static let maxFileCount = 10
    }

    public enum CompromisedPasswords {
        public static let baseUrl = "https://credential-check.protonweb.com"

        /// Minimum spacing between two full corpus re-scans (rolling 24h). A created/updated login
        /// is still checked immediately regardless, because it is a cache-miss in the checker.
        public static let minimumCheckInterval = 24 * 60 * 60

        public static func lastCorpusChangeKey(_ userId: String) -> String {
            "compromisedPasswordsLastChange.\(userId)"
        }

        /// Wall-clock time of the last full scan, as opposed to the corpus's own `last_change`.
        public static func lastRunKey(_ userId: String) -> String {
            "compromisedPasswordsLastRun.\(userId)"
        }
    }

    // swiftlint:disable:next type_name
    public enum QA {
        public static let forceDisplayUpgradeAppBanner = "forceDisplayUpgradeAppBanner"
        public static let resetTipsStateOnLaunch = "resetTipsStateOnLaunch"
        public static let forceShowTips = "forceShowTips"
        public static let searchAndListSecureLink = "searchAndListSecureLink"
        public static let forcePasswordPolicy = "forcePasswordPolicy" // gitleaks:allow
        public static let passwordPolicy = "passwordPolicy" // gitleaks:allow
        public static let useSwiftUIList = "useSwiftUIList"
        public static let forceUsStore = "forceUsStore"
        public static let hidePassPlusPlan = "hidePassPlusPlan"
        public static let hideProtonUnlimitedPlan = "hideProtonUnlimitedPlan"
    }
}

public enum ProtonLink {
    public static let howToImport = "https://proton.me/support/pass-import"
    public static let privacyPolicy = "https://proton.me/legal/privacy"
    public static let termsOfService = "https://proton.me/legal/terms"
    public static let youtubeTutorial = "https://www.youtube.com/watch?v=Nm4DCAjePOM"
    public static let recoverEncryptedData = "https://proton.me/support/recover-encrypted-messages-files"
    public static let popularServices = "https://proton.me/download/pass/popular-services/services.json"
}

/// The following enum contains all the keys liked to the data contained in the custom plists `Pass-Constant-Black`
/// and `Pass-Constant-Prod`
public enum ConstantPlistKey {
    public enum PlistFiles: String {
        case black = "Pass-Constant-Black"
        case prod = "Pass-Constant-Prod"
        case scientist = "Pass-Constant-Scientist"
    }

    public enum Keys: String {
        case signupDomain = "SIGNUP_DOMAIN"
        case captchaHost = "CAPTCHA_HOST"
        case humanVerificationHost = "HUMAN_VERIFICATION_HOST"
        case accountHost = "ACCOUNT_HOST"
        case defaultHost = "DEFAULT_HOST"
        case apiHost = "API_HOST"
        case defaultPath = "DEFAULT_PATH"
        case sentryDSN = "SENTRY_DSN"
    }
}
