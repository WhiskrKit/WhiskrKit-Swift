//
//  NavigationTitleColors.swift
//  WhiskrKit
//
//  Copyright (c) 2026 Dennis Vermeulen
//  Licensed under the MIT License. See LICENSE file for details.
//

import SwiftUI

extension View {
    /// Draws the navigation bar's title and subtitle in the theme's colors.
    ///
    /// SwiftUI ignores the color of a `navigationTitle`, and drawing the texts as toolbar
    /// items changes their font and position. This sets only the color on the system's
    /// own title. The default label colors are left to the system, so a survey without
    /// its own text colors keeps the standard bar.
    func navigationTitleColors(title: Color, subtitle: Color) -> some View {
        background(
            NavigationTitleColors(
                title: title == .primary ? nil : UIColor(title),
                subtitle: subtitle == .secondary ? nil : UIColor(subtitle)
            )
            .accessibilityHidden(true)
        )
    }
}

private struct NavigationTitleColors: UIViewControllerRepresentable {
    let title: UIColor?
    let subtitle: UIColor?

    func makeUIViewController(context: Context) -> NavigationTitleColorsController {
        NavigationTitleColorsController()
    }

    func updateUIViewController(_ controller: NavigationTitleColorsController, context: Context) {
        controller.titleColor = title
        controller.subtitleColor = subtitle
        controller.apply()
    }
}

/// An empty child of the screen, which gives it access to the screen's navigation item.
final class NavigationTitleColorsController: UIViewController {
    var titleColor: UIColor?
    var subtitleColor: UIColor?

    override func loadView() {
        view = UIView()
        view.isUserInteractionEnabled = false
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        apply()
    }

    func apply() {
        guard titleColor != nil || subtitleColor != nil,
              let bar = navigationController?.navigationBar,
              let item = navigationScreen?.navigationItem
        else { return }

        item.standardAppearance = colored(item.standardAppearance ?? bar.standardAppearance)
        item.compactAppearance = (item.compactAppearance ?? bar.compactAppearance).map(colored)
        // Without one of its own, a bar at the top of its content has no background.
        item.scrollEdgeAppearance = colored(item.scrollEdgeAppearance ?? bar.scrollEdgeAppearance ?? {
            let appearance = UINavigationBarAppearance()
            appearance.configureWithTransparentBackground()
            return appearance
        }())
    }

    /// The ancestor that sits directly in the navigation controller.
    private var navigationScreen: UIViewController? {
        var controller: UIViewController? = self
        while let current = controller, !(current.parent is UINavigationController) {
            controller = current.parent
        }
        return controller
    }

    private func colored(_ appearance: UINavigationBarAppearance) -> UINavigationBarAppearance {
        let appearance = UINavigationBarAppearance(barAppearance: appearance)
        if let titleColor {
            appearance.titleTextAttributes[.foregroundColor] = titleColor
        }
        if #available(iOS 26, *), let subtitleColor {
            appearance.subtitleTextAttributes[.foregroundColor] = subtitleColor
        }
        return appearance
    }
}
