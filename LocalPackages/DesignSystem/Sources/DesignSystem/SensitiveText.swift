//
// SensitiveText.swift
// Proton Pass - Created on 16/11/2026.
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

import SwiftUI

/// Read-only counterpart of `SensitiveTextField`: covered by a string of "•" until tapped.
/// Not a text field, so it brings up no keyboard and no keyboard toolbar.
public struct SensitiveText: View {
    @State private var isRevealed = false
    let text: String
    let font: UIFont

    public init(_ text: String, font: UIFont = .body) {
        self.text = text
        self.font = font
    }

    public var body: some View {
        Button { isRevealed.toggle() } label: {
            Text(verbatim: isRevealed ? text : String(repeating: "•", count: min(20, text.count)))
                .font(Font(font))
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
