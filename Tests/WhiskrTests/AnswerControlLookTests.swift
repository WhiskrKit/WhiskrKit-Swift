//
//  AnswerControlLookTests.swift
//  WhiskrKitTests
//
//  Copyright (c) 2026 Dennis Vermeulen
//  Licensed under the MIT License. See LICENSE file for details.
//

import SwiftUI
import Testing
@testable import WhiskrKit

@MainActor
@Suite("Answer control look")
struct AnswerControlLookTests {
    typealias RGBA = BrandingContrast.RGBA

    private static let navy = RGBA(red: 0x1B / 255, green: 0x1B / 255, blue: 0x2F / 255)
    private static let cream = RGBA(red: 1, green: 0xF8 / 255, blue: 0xE7 / 255)

    private func environment(_ scheme: ColorScheme) -> EnvironmentValues {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        return environment
    }

    private func resolve(_ color: Color, in scheme: ColorScheme) -> RGBA {
        let environment = environment(scheme)
        return environment.withPinnedTraits { color.rgba(in: environment) }
    }

    private func systemBackgrounds(in scheme: ColorScheme) -> [RGBA] {
        [Color(.systemBackground), Color(.secondarySystemBackground)].map { resolve($0, in: scheme) }
    }

    private func look(on background: RGBA?, in scheme: ColorScheme) -> AnswerControlLook {
        AnswerControlLook(background: background, systemBackgrounds: systemBackgrounds(in: scheme), current: scheme)
    }

    @Test("The background decides, not the device's mode", arguments: [ColorScheme.light, .dark])
    func followsBackground(scheme: ColorScheme) {
        #expect(look(on: Self.navy, in: scheme).colorScheme == .dark)
        #expect(look(on: Self.cream, in: scheme).colorScheme == .light)
        #expect(look(on: Self.navy, in: scheme).backdrop == Self.navy)
    }

    @Test("Without a background the device's mode decides", arguments: [ColorScheme.light, .dark])
    func noBackground(scheme: ColorScheme) {
        #expect(look(on: nil, in: scheme).colorScheme == scheme)
        #expect(look(on: nil, in: scheme).backdrop == nil)
    }

    /// `.systemStyle` sets the toast to a system background; it must look as it always did.
    @Test("System backgrounds keep the standard look", arguments: [ColorScheme.light, .dark])
    func systemBackgroundsUntouched(scheme: ColorScheme) {
        for background in systemBackgrounds(in: scheme) {
            #expect(look(on: background, in: scheme).colorScheme == scheme)
            #expect(look(on: background, in: scheme).backdrop == nil)
        }
    }

    @Test("A translucent background is judged by what shows through")
    func translucent() {
        let faintNavy = RGBA(red: Self.navy.red, green: Self.navy.green, blue: Self.navy.blue, alpha: 0.1)
        #expect(look(on: faintNavy, in: .light).colorScheme == .light)
        #expect(look(on: faintNavy, in: .light).backdrop?.alpha == 1)
        #expect(look(on: faintNavy, in: .dark).colorScheme == .dark)
    }

    /// Checks the controls' real colors on 216 backgrounds, mid-tones included.
    @Test("Outline, numbers, labels and counter are readable on any custom background", arguments: [ColorScheme.light, .dark])
    func readableEverywhere(scheme: ColorScheme) throws {
        let steps = stride(from: 0.0, through: 1.0, by: 0.2)
        for red in steps { for green in steps { for blue in steps {
            let look = look(on: RGBA(red: red, green: green, blue: blue), in: scheme)
            // Nil only where the background is one of the system's own.
            guard let backdrop = look.backdrop else { continue }
            let primary = resolve(.primary, in: look.colorScheme)

            // Outline of the selected score, against the survey.
            let outline = BrandingContrast.blend(primary, over: backdrop)
            #expect(BrandingContrast.ratio(outline, backdrop) >= 3, "outline on \(backdrop)")

            // Number on an unselected score.
            let fill = BrandingContrast.blend(resolve(Color(.systemGray4).opacity(0.6), in: look.colorScheme), over: backdrop)
            let number = BrandingContrast.blend(primary, over: fill)
            #expect(BrandingContrast.ratio(number, fill) >= 4.5, "number on \(backdrop)")

            // End labels and counter.
            for color in [Color.secondary, .orange] {
                let text = BrandingContrast.textColor(preferred: resolve(color, in: look.colorScheme), background: backdrop)
                #expect(BrandingContrast.ratio(BrandingContrast.blend(text, over: backdrop), backdrop) >= 4.5, "\(color) on \(backdrop)")
            }
        } } }
    }

    @Test("An unselected thumb is readable in both looks", arguments: [ColorScheme.light, .dark])
    func thumb(scheme: ColorScheme) {
        let fill = resolve(Color(.systemGray6), in: scheme)
        let label = BrandingContrast.blend(resolve(.primary, in: scheme), over: fill)
        let icon = BrandingContrast.blend(resolve(.secondary, in: scheme), over: fill)
        #expect(BrandingContrast.ratio(label, fill) >= 4.5)
        #expect(BrandingContrast.ratio(icon, fill) >= 3)
    }

    @Test("Each surface uses its own theme background; the iPad panel uses none")
    func surfaces() {
        var theme = WhiskrKitTheme.systemStyle
        theme.container = .init(
            sheet: .init(backgroundColor: .red),
            fullScreen: .init(backgroundColor: .green),
            toast: .init(backgroundColor: .blue)
        )
        #expect(SurveySurface.sheet.themeBackground(in: theme, isOnPanelSurface: false) == .red)
        #expect(SurveySurface.fullScreen.themeBackground(in: theme, isOnPanelSurface: false) == .green)
        #expect(SurveySurface.toast.themeBackground(in: theme, isOnPanelSurface: false) == .blue)
        #expect(SurveySurface.sheet.themeBackground(in: theme, isOnPanelSurface: true) == nil)

        theme.container = nil
        for surface in [SurveySurface.toast, .sheet, .fullScreen] {
            #expect(surface.themeBackground(in: theme, isOnPanelSurface: false) == nil)
        }
    }
}
