//
// InviteUserToShareRequestTests.swift
// Proton Pass - Created on 05/11/2026.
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

@testable import Client
import Entities
import Foundation
import Testing
import TestingToolkit

@Suite(.tags(.endpoint))
struct InviteUserToShareRequestTests {
    @Test func `existing user invite encodes HideSensitiveContent when hidden`() throws {
        let sut = InviteUserToShareRequest(keys: [],
                                           email: "john.doe@example.com",
                                           targetType: .vault,
                                           shareRole: .read,
                                           itemId: nil,
                                           hideSensitiveContent: true)
        #expect(try sortedPrettyJSON(sut) == """
        {
          "Email" : "john.doe@example.com",
          "HideSensitiveContent" : true,
          "Keys" : [

          ],
          "ShareRoleID" : "3",
          "TargetType" : 1
        }
        """)
    }

    @Test func `existing user invite sends HideSensitiveContent false by default`() throws {
        let sut = InviteUserToShareRequest(keys: [],
                                           email: "john.doe@example.com",
                                           targetType: .vault,
                                           shareRole: .read,
                                           itemId: nil)
        #expect(try sortedPrettyJSON(sut) == """
        {
          "Email" : "john.doe@example.com",
          "HideSensitiveContent" : false,
          "Keys" : [

          ],
          "ShareRoleID" : "3",
          "TargetType" : 1
        }
        """)
    }
}
