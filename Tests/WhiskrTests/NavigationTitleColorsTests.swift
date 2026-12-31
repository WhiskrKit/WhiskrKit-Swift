//
//  NavigationTitleColorsTests.swift
//  WhiskrKit
//
//  Copyright (c) 2026 Dennis Vermeulen
//  Licensed under the MIT License. See LICENSE file for details.
//

import SwiftUI
import Testing
import UIKit
@testable import WhiskrKit

@MainActor
@Suite("Navigation title colors")
struct NavigationTitleColorsTests {

    private let screen = UIViewController()
    private let navigation: UINavigationController
    private let controller = NavigationTitleColorsController()

    init() {
        navigation = UINavigationController(rootViewController: screen)
        // SwiftUI nests the controller, so it isn't a direct child of the screen.
        let container = UIViewController()
        screen.addChild(container)
        container.addChild(controller)
    }

    @Test("The theme's colors reach the bar, both at the top and while scrolled")
    func customColors() throws {
        controller.titleColor = .red
        controller.subtitleColor = .blue
        controller.apply()

        let item = screen.navigationItem
        for appearance in [try #require(item.standardAppearance), try #require(item.scrollEdgeAppearance)] {
            #expect(appearance.titleTextAttributes[.foregroundColor] as? UIColor == .red)
            if #available(iOS 26, *) {
                #expect(appearance.subtitleTextAttributes[.foregroundColor] as? UIColor == .blue)
            }
        }
    }

    @Test("Without custom colors the bar is left alone")
    func defaultColors() {
        controller.apply()
        #expect(screen.navigationItem.standardAppearance == nil)
        #expect(screen.navigationItem.scrollEdgeAppearance == nil)
    }

    @Test("Only this screen changes, not the bar itself")
    func barUntouched() {
        let before = navigation.navigationBar.standardAppearance.titleTextAttributes[.foregroundColor] as? UIColor
        controller.titleColor = .red
        controller.apply()
        #expect(navigation.navigationBar.standardAppearance.titleTextAttributes[.foregroundColor] as? UIColor == before)
    }
}
