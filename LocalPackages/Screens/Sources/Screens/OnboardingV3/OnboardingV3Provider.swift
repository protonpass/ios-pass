//
// OnboardingV3Provider.swift
// Proton Pass - Created on 19/11/2026.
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

import DesignSystem
import SwiftUI

enum OnboardingV3Provider: CaseIterable, Hashable {
    case onePassword, applePasswords, bitwarden, brave, dashlane, enpass, firefox, chrome
    case keePass, keeper, lastPass, edge, nordPass, protonPass, roboform

    var name: String {
        switch self {
        case .onePassword: "1Password"
        case .applePasswords: "Apple Passwords"
        case .bitwarden: "Bitwarden"
        case .brave: "Brave"
        case .dashlane: "Dashlane"
        case .enpass: "Enpass"
        case .firefox: "Firefox"
        case .chrome: "Google Chrome"
        case .keePass: "KeePass"
        case .keeper: "Keeper"
        case .lastPass: "LastPass"
        case .edge: "Microsoft Edge"
        case .nordPass: "NordPass"
        case .protonPass: "Proton Pass"
        case .roboform: "Roboform"
        }
    }

    var icon: Image {
        switch self {
        case .onePassword: PassIcon.provider1Password
        case .applePasswords: PassIcon.providerApplePasswords
        case .bitwarden: PassIcon.providerBitwarden
        case .brave: PassIcon.providerBrave
        case .dashlane: PassIcon.providerDashlane
        case .enpass: PassIcon.providerEnpass
        case .firefox: PassIcon.providerFirefox
        case .chrome: PassIcon.providerChrome
        case .keePass: PassIcon.providerKeePass
        case .keeper: PassIcon.providerKeeper
        case .lastPass: PassIcon.providerLastPass
        case .edge: PassIcon.providerEdge
        case .nordPass: PassIcon.providerNordPass
        case .protonPass: PassIcon.passIcon
        case .roboform: PassIcon.providerRoboform
        }
    }

    var supportsEasyImport: Bool {
        switch self {
        case .brave, .edge, .firefox: false
        default: true
        }
    }
}
