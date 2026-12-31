//
//  SubtitleColorTests.swift
//  WhiskrKit
//
//  Copyright (c) 2026 Dennis Vermeulen
//  Licensed under the MIT License. See LICENSE file for details.
//

import SwiftUI
import Testing
@testable import WhiskrKit

/// Subtitles used to be drawn at half opacity, which took most custom colors below 4.5:1.
@MainActor
@Suite("Subtitle colors")
struct SubtitleColorTests {

    enum Style: CaseIterable {
        case subtitle, subheadline, toastDescription, toastDescriptionFromSubheadline
    }

    struct Colors {
        let text: BrandingContrast.RGBA
        let background: BrandingContrast.RGBA
    }

    private nonisolated static let colors = [
        Colors(text: .init(red: 0.647, green: 0.647, blue: 0.753), background: .init(red: 0.106, green: 0.106, blue: 0.184)),
        Colors(text: .init(red: 0.353, green: 0.353, blue: 0.447), background: .init(red: 1, green: 0.973, blue: 0.906)),
        Colors(text: .init(red: 0.267, green: 0.267, blue: 0.267), background: .white),
    ]

    /// Best contrast any pixel of the drawn text reaches. The large block glyph is
    /// solid, so this is the text color itself and not an anti-aliased edge.
    private func drawnContrast(_ style: Style, _ colors: Colors) throws -> Double {
        var theme = WhiskrKitTheme.systemStyle
        let text = WhiskrKitTheme.TextTheme(font: .system(size: 40), color: Color(colors.text))
        switch style {
        case .subtitle: theme.subtitle = text
        case .subheadline, .toastDescriptionFromSubheadline: theme.subheadline = text
        case .toastDescription: theme.container?.toast?.description = text
        }
        let glyph = Text(verbatim: "█")
        let view = Group {
            switch style {
            case .subtitle: glyph.subtitle()
            case .subheadline: glyph.subheadline()
            case .toastDescription, .toastDescriptionFromSubheadline: glyph.toastDescription()
            }
        }
        .background(Color(colors.background))
        .environment(\.WhiskrKitTheme, theme)

        let image = try #require(ImageRenderer(content: view).cgImage)
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = try #require(CGContext(
            data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return stride(from: 0, to: pixels.count, by: 4)
            .filter { pixels[$0 + 3] == 255 }
            .map {
                BrandingContrast.ratio(
                    .init(red: Double(pixels[$0]) / 255, green: Double(pixels[$0 + 1]) / 255, blue: Double(pixels[$0 + 2]) / 255),
                    colors.background
                )
            }
            .max() ?? 0
    }

    @Test("A theme's subtitle color keeps its full contrast", arguments: Style.allCases, colors)
    func keepsContrast(style: Style, colors: Colors) throws {
        let asGiven = BrandingContrast.ratio(colors.text, colors.background)
        try #require(asGiven >= BrandingContrast.minimumRatio)
        #expect(abs(try drawnContrast(style, colors) - asGiven) < 0.15)
    }
}
