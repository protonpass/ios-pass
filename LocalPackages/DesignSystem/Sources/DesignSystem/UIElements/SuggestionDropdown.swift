//
// SuggestionDropdown.swift
// Proton Pass - Created on 26/11/2026.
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

/// A list of suggestions for a text field, followed by a footer row.
/// Attach it below its field with `dropdown(isPresented:content:)`.
public struct SuggestionDropdown<Item: Hashable, Row: View, Footer: View>: View {
    private let items: [Item]
    private let onSelect: (Item) -> Void
    private let row: (Item) -> Row
    private let onSelectFooter: () -> Void
    private let footer: () -> Footer
    @Environment(\.colorScheme) private var colorScheme

    public init(items: [Item],
                onSelect: @escaping (Item) -> Void,
                @ViewBuilder row: @escaping (Item) -> Row,
                onSelectFooter: @escaping () -> Void,
                @ViewBuilder footer: @escaping () -> Footer) {
        self.items = items
        self.onSelect = onSelect
        self.row = row
        self.onSelectFooter = onSelectFooter
        self.footer = footer
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(items, id: \.self) { item in
                button(action: { onSelect(item) }, label: { row(item) })
                Divider()
            }
            button(action: onSelectFooter, label: footer)
        }
        .background(PassColor.backgroundWeak, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(PassColor.borderWeak))
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.3 : 0.1), radius: 12, y: 6)
        .animation(.default, value: items)
    }
}

private extension SuggestionDropdown {
    func button(action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action) {
            label()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

public extension View {
    /// Shows `content` below this view, drawn over the views that follow it in the same stack.
    func dropdown(isPresented: Bool, spacing: CGFloat = 8, @ViewBuilder content: () -> some View) -> some View {
        modifier(DropdownModifier(isPresented: isPresented, spacing: spacing, dropdown: content()))
    }
}

private struct DropdownModifier<Dropdown: View>: ViewModifier {
    let isPresented: Bool
    let spacing: CGFloat
    let dropdown: Dropdown
    @State private var anchorHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { anchorHeight = $0 }
            .overlay(alignment: .top) {
                if isPresented {
                    dropdown
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(y: anchorHeight + spacing)
                        .transition(.opacity)
                }
            }
            .animation(.default, value: isPresented)
            .zIndex(1)
    }
}
