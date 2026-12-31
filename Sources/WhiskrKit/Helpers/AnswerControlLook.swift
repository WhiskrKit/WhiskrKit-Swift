//
//  AnswerControlLook.swift
//  WhiskrKit
//
//  Copyright (c) 2026 Dennis Vermeulen
//  Licensed under the MIT License. See LICENSE file for details.
//

import SwiftUI

/// Which of the SDK's own fixed looks the answer controls use on a survey's background.
///
/// Answer controls are deliberately not themeable (see ``ScaleRatingPalette``), but the
/// background behind them is. Their light and dark looks therefore follow that
/// background, not the device's light or dark mode: a dark survey in light mode gets
/// the dark look. No theme color ends up in a control.
struct AnswerControlLook: Equatable {
    /// The look the controls are drawn in.
    let colorScheme: ColorScheme
    /// The custom background behind the controls, opaque. `nil` on one of the system's
    /// own backgrounds, where the controls keep their standard colors.
    let backdrop: BrandingContrast.RGBA?

    /// - Parameters:
    ///   - background: The survey's background, or `nil` when the theme sets none.
    ///   - systemBackgrounds: The system backgrounds in `current`. The first one is
    ///     what a translucent `background` sits on.
    ///   - current: The light or dark mode the survey is shown in.
    init(
        background: BrandingContrast.RGBA?,
        systemBackgrounds: [BrandingContrast.RGBA],
        current: ColorScheme
    ) {
        guard let background, !systemBackgrounds.contains(background) else {
            colorScheme = current
            backdrop = nil
            return
        }
        let backdrop = BrandingContrast.blend(background, over: systemBackgrounds.first ?? .white)
        // The light look draws in black, the dark look in white. The better of the two
        // always reaches 4.5:1, on mid-tones too.
        let prefersLight = BrandingContrast.ratio(.black, backdrop) >= BrandingContrast.ratio(.white, backdrop)
        colorScheme = prefersLight ? .light : .dark
        self.backdrop = backdrop
    }
}

// MARK: - Surface

/// What a survey is drawn on.
enum SurveySurface {
    case toast
    case sheet
    case fullScreen

    /// The theme's background for this surface, or `nil` when the system draws it. The
    /// iPad floating panel draws glass or material, never the theme's sheet color.
    func themeBackground(in theme: WhiskrKitTheme, isOnPanelSurface: Bool) -> Color? {
        switch self {
        case .toast: theme.container?.toast?.backgroundColor
        case .sheet: isOnPanelSurface ? nil : theme.container?.sheet?.backgroundColor
        case .fullScreen: theme.container?.fullScreen?.backgroundColor
        }
    }
}

private struct SurveySurfaceKey: EnvironmentKey {
    static let defaultValue: SurveySurface? = nil
}

private struct AnswerControlBackdropKey: EnvironmentKey {
    static let defaultValue: BrandingContrast.RGBA? = nil
}

extension EnvironmentValues {
    /// The container the survey is shown in. `nil` outside one, where the controls
    /// follow the device's light or dark mode.
    var surveySurface: SurveySurface? {
        get { self[SurveySurfaceKey.self] }
        set { self[SurveySurfaceKey.self] = newValue }
    }

    /// The look that suits `surface` in the current theme. `nil` is outside a container.
    fileprivate func answerControlLook(on surface: SurveySurface?) -> AnswerControlLook {
        withPinnedTraits {
            AnswerControlLook(
                background: surface?
                    .themeBackground(in: WhiskrKitTheme, isOnPanelSurface: isOnPanelSurface)?
                    .rgba(in: self),
                systemBackgrounds: [Color(.systemBackground), Color(.secondarySystemBackground)]
                    .map { $0.rgba(in: self) },
                current: colorScheme
            )
        }
    }

    /// ``AnswerControlLook/backdrop`` of the surrounding controls.
    fileprivate var answerControlBackdrop: BrandingContrast.RGBA? {
        get { self[AnswerControlBackdropKey.self] }
        set { self[AnswerControlBackdropKey.self] = newValue }
    }
}

// MARK: - Modifiers

private struct AnswerControlLookModifier: ViewModifier {
    @Environment(\.self) private var environment

    func body(content: Content) -> some View {
        let look = environment.answerControlLook(on: environment.surveySurface)
        content
            .environment(\.colorScheme, look.colorScheme)
            .environment(\.answerControlBackdrop, look.backdrop)
    }
}

private struct SurveyNavigationBarLookModifier: ViewModifier {
    @Environment(\.self) private var environment
    let surface: SurveySurface

    func body(content: Content) -> some View {
        let look = environment.answerControlLook(on: surface)
        content.toolbarColorScheme(look.backdrop == nil ? nil : look.colorScheme, for: .navigationBar)
    }
}

private struct ReadableOnSurveyModifier: ViewModifier {
    @Environment(\.self) private var environment
    let color: Color

    private var readable: Color {
        guard let backdrop = environment.answerControlBackdrop else { return color }
        return environment.withPinnedTraits {
            Color(BrandingContrast.textColor(preferred: color.rgba(in: environment), background: backdrop))
        }
    }

    func body(content: Content) -> some View {
        content.foregroundStyle(readable)
    }
}

extension View {
    /// Draws answer controls in the light or dark look that suits the survey's
    /// background. Put it on the controls only: everything inside resolves its dynamic
    /// colors in that look, which the theme's own colors must not.
    func answerControlLook() -> some View {
        modifier(AnswerControlLookModifier())
    }

    /// Draws the navigation bar in the light or dark look that suits the survey's
    /// background. On the system's own backgrounds the bar follows the device.
    func surveyNavigationBarLook(on surface: SurveySurface) -> some View {
        modifier(SurveyNavigationBarLookModifier(surface: surface))
    }

    /// Text drawn in `color` directly on the survey's background, inside
    /// ``answerControlLook()``. On a custom background it is strengthened to 4.5:1 when
    /// needed: `.secondary` is translucent, so on many of them it is too faint in both
    /// looks. On the system's own backgrounds it is `color` itself.
    func readableOnSurvey(_ color: Color) -> some View {
        modifier(ReadableOnSurveyModifier(color: color))
    }
}

// MARK: - Resolving colors

extension EnvironmentValues {
    /// Dynamic system colors resolve against the current trait collection, which can lag
    /// behind the SwiftUI environment (a stale light trait while the survey is dark picks
    /// the wrong shade). Pins it to the environment's scheme while `body` runs.
    func withPinnedTraits<T>(_ body: () -> T) -> T {
        var result: T?
        UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light).performAsCurrent {
            result = body()
        }
        return result!
    }
}

extension Color {
    func rgba(in environment: EnvironmentValues) -> BrandingContrast.RGBA {
        let resolved = resolve(in: environment)
        return BrandingContrast.RGBA(
            red: Double(resolved.red),
            green: Double(resolved.green),
            blue: Double(resolved.blue),
            alpha: Double(resolved.opacity)
        )
    }

    init(_ rgba: BrandingContrast.RGBA) {
        self.init(.sRGB, red: rgba.red, green: rgba.green, blue: rgba.blue, opacity: rgba.alpha)
    }
}
