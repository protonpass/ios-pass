//
// PlanCapabilities.swift
// Proton Pass - Created on 03/11/2026.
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
//

import Foundation

public struct StorageLimits: Hashable, Sendable {
    public let allowed: Bool
    public let maxFileSizeInBytes: Int
    public let used: Int
    public let quota: Int
}

public struct PlanFeatures: Hashable, Sendable {
    public let customFields: Bool
    public let itemHistory: Bool
    public let itemSharing: Bool
    public let folderSharing: Bool
    public let publicLinkCreation: Bool
}

public struct MonitorFeatures: Hashable, Sendable {
    public let inactive2FA: Bool
    public let darkWeb: Bool
    public let maxCustomEmails: Int
    public let compromisedPasswords: Bool
    public let deduplication: Bool
}

public enum FeatureAccess: Sendable, Equatable {
    case allowed
    case upsell
    case b2bUpsell(canUpgrade: Bool)
}

public enum UpsellAudience: Sendable {
    case none
    case free
    case admin
    case member
}

public extension Plan {
    var upsellAudience: UpsellAudience {
        if b2bUpsell {
            return manageSubscription ? .admin : .member
        }
        return isFreeUser && !hideUpgrade ? .free : .none
    }

    var shouldUpsell: Bool {
        upsellAudience != .none
    }

    var fileAttachmentsAccess: FeatureAccess {
        access(allowed: storageAllowed)
    }

    var darkWebMonitorAccess: FeatureAccess {
        access(allowed: monitorDarkWeb)
    }

    func monitorAccess(for kind: WeaknessKind) -> FeatureAccess {
        switch kind {
        case .weakPassword:
            .allowed

        case .reusedPassword:
            access(allowed: monitorReusedPasswords ?? false)

        case .compromisedPassword:
            access(allowed: monitorCompromisedPasswords)

        case .missing2FA:
            access(allowed: monitorInactive2FA)
        }
    }
}

private extension Plan {
    func access(allowed: Bool) -> FeatureAccess {
        guard !allowed else { return .allowed }
        return b2bUpsell ? .b2bUpsell(canUpgrade: manageSubscription) : .upsell
    }
}
