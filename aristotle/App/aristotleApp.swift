//
//  AristotleApp.swift
//  Aristotle
//

import SwiftUI

@main
struct AristotleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra("Aristotle", image: "MenuBarIcon") {
            Text("Aristotle · ⌥Space")

            Divider()

            Button("Open Aristotle") {
                SettingsWindowController.shared.showWindow()
            }

            Divider()

            Button("Quit Aristotle") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
