//
//  aristotleApp.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI
import AppKit

@main
struct aristotleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra("Aristotle", image: "MenuBarIcon") {
            Button("Aristotle") {}
                .keyboardShortcut(.space, modifiers: .option)
                .disabled(true)

            Divider()

            Button("Open Aristotle") {
                MainWindowController.shared.showWindow()
            }

            Divider()

            Button("Quit Aristotle") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
