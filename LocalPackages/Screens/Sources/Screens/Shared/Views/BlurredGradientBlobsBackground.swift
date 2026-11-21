//
// BlurredGradientBlobsBackground.swift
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

struct BlurredGradientBlobsBackground: View {
    private struct Blob {
        let origin: CGPoint
        let colors: [Color]
    }

    // The design's warm tones are pale pinks; the note and marigold tokens tint the background yellow
    private static let blushPink = Color(red: 1, green: 0.761, blue: 0.839)
    private static let orchidPink = Color(red: 0.878, green: 0.627, blue: 0.784)
    private static let dustyPink = Color(red: 0.941, green: 0.69, blue: 0.753)
    private static let mauve = Color(red: 0.753, green: 0.541, blue: 0.69)

    private static let designSize = CGSize(width: 393, height: 852)
    private static let blobDiameter: CGFloat = 400
    private static let blobs: [Blob] = [
        .init(origin: .init(x: -81.34, y: -45.12),
              colors: [PassColor.loginInteractionNormMajor1, PassColor.controlBrandFill]),
        .init(origin: .init(x: -112.99, y: 95.41),
              colors: [PassColor.loginInteractionNormMajor2, PassColor.loginInteractionNorm]),
        .init(origin: .init(x: 111.06, y: 146.28),
              colors: [PassColor.passwordInteractionNormMajor1, PassColor.loginInteractionNormMajor1]),
        .init(origin: .init(x: 177.64, y: 420.65),
              colors: [blushPink, orchidPink]),
        .init(origin: .init(x: -3.5, y: 426),
              colors: [dustyPink, mauve])
    ]

    var body: some View {
        GeometryReader { proxy in
            let scaleX = proxy.size.width / Self.designSize.width
            let scaleY = proxy.size.height / Self.designSize.height
            ZStack(alignment: .topLeading) {
                ForEach(Self.blobs.indices, id: \.self) { index in
                    let blob = Self.blobs[index]
                    Circle()
                        .fill(LinearGradient(colors: blob.colors,
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                        .frame(width: Self.blobDiameter * scaleX, height: Self.blobDiameter * scaleX)
                        .offset(x: blob.origin.x * scaleX, y: blob.origin.y * scaleY)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            .blur(radius: 40)
            .opacity(0.2)
        }
        .background(PassColor.backgroundNorm)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
