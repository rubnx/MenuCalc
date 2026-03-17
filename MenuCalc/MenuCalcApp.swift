//
//  MenuCalcApp.swift
//  MenuCalc
//
//  Created by Ruben Ruiz on 5/2/26.
//

import AppKit
import SwiftUI

@main
struct MenuCalcApp: App {
    // Keep a strong reference alive for the app lifetime.
    private let statusBarController: StatusBarController?

    init() {
        let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        statusBarController = isRunningTests ? nil : StatusBarController()

        guard !isRunningTests else {
            return
        }

        NSApp.setActivationPolicy(.accessory)

        if let icon = NSImage(named: "AppIcon") ??
            Bundle.main.path(forResource: "AppIcon", ofType: "icns")
                .flatMap({ NSImage(contentsOfFile: $0) }) {
            NSApp.applicationIconImage = icon
        }
    }

    var body: some Scene {
        // Intentionally avoid a normal main window.
        Settings {
            EmptyView()
        }
    }
}
