//
// KeyboardAwareModifier.swift
// Proton Pass - Created on 01/08/2024.
// Copyright (c) 2024 Proton Technologies AG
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

import Combine
import SwiftUI

struct KeyboardAwareModifier: ViewModifier {
    @State private var keyboardHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .animation(.default, value: keyboardHeight)
            .padding(.bottom, keyboardHeight)
            .onKeyboardHeightChange { keyboardHeight = $0 }
    }
}

public extension View {
    func keyboardAwarePadding() -> some View {
        modifier(KeyboardAwareModifier())
    }

    /// Reports the keyboard's height when it shows and `0` when it hides
    func onKeyboardHeightChange(perform action: @escaping (CGFloat) -> Void) -> some View {
        let center = NotificationCenter.default
        let shown = center.publisher(for: UIResponder.keyboardWillShowNotification)
            .compactMap { ($0.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue.height }
        let hidden = center.publisher(for: UIResponder.keyboardWillHideNotification)
            .map { _ in CGFloat(0) }
        return onReceive(shown.merge(with: hidden), perform: action)
    }
}
