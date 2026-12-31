//
//  PoweredByBadge.swift
//  WhiskrKit
//
//  Copyright (c) 2026 Dennis Vermeulen
//  Licensed under the MIT License. See LICENSE file for details.
//

import SwiftUI

/// The "Powered by WhiskrKit" badge, shown below the submit button when the server
/// asks for it (`branding.visible`). Purely decorative: not tappable, no link.
struct PoweredByBadge: View {
    @Environment(\.WhiskrKitTheme) private var theme
    @Environment(\.self) private var environment
    @Environment(\.isOnPanelSurface) private var isOnPanelSurface
    @ScaledMetric(relativeTo: .caption) private var logoSize: CGFloat = 12
    /// Extra space above the badge, on top of the container's 8pt stack spacing, so it
    /// sits about 16pt below the submit button and reads as separate from it.
    @ScaledMetric(relativeTo: .caption) private var topPadding: CGFloat = 8

    /// What the survey sits on, used to keep the text readable.
    let surface: SurveySurface

    private var background: Color {
        surface.themeBackground(in: theme, isOnPanelSurface: isOnPanelSurface)
            ?? (surface == .toast ? Color(.secondarySystemBackground) : Color(.systemBackground))
    }

    private var textColor: Color {
        environment.withPinnedTraits {
            Color(BrandingContrast.textColor(
                preferred: theme.subheadline.color.rgba(in: environment),
                background: background.rgba(in: environment),
                canvas: Color(.systemBackground).rgba(in: environment)
            ))
        }
    }

    private let label = LocalizedStringResource.poweredByLabel("WhiskrKit")

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Image("WhiskrKitLogo", bundle: .module)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: logoSize, height: logoSize)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                .accessibilityHidden(true)
            Text(label)
                .font(.caption)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(textColor)
        .frame(maxWidth: .infinity)
        .padding(.top, topPadding)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

private struct OnPanelSurfaceKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True inside the iPad floating panel, whose glass or material surface replaces
    /// the theme's sheet background color.
    var isOnPanelSurface: Bool {
        get { self[OnPanelSurfaceKey.self] }
        set { self[OnPanelSurfaceKey.self] = newValue }
    }
}
