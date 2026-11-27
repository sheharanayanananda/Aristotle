//
//  MainWindowController.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import SwiftUI

@MainActor
public final class MainWindowController: NSObject, NSWindowDelegate {
    public static let shared = MainWindowController()

    private var window: NSWindow?

    private override init() {
        super.init()
    }

    public func showWindow() {
        if window == nil {
            let hostingController = NSHostingController(rootView: MainAppView())
            let newWindow = NSWindow(contentViewController: hostingController)
            newWindow.title = "Aristotle"
            newWindow.setContentSize(NSSize(width: 760, height: 500))
            newWindow.minSize = NSSize(width: 700, height: 460)
            newWindow.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            newWindow.collectionBehavior.insert(.fullScreenNone)
            newWindow.standardWindowButton(.zoomButton)?.isEnabled = false

            // Native macOS toolbar configuration for standard titlebar metrics & traffic lights inset
            let toolbar = NSToolbar(identifier: "AristotleSettingsToolbar")
            toolbar.showsBaselineSeparator = false
            newWindow.toolbar = toolbar
            newWindow.toolbarStyle = .unified
            newWindow.titleVisibility = .hidden
            newWindow.titlebarAppearsTransparent = true

            newWindow.isReleasedWhenClosed = false
            newWindow.delegate = self
            newWindow.center()
            self.window = newWindow
        }

        // Show in Dock while window is open, then activate and bring to front
        NSApp.setActivationPolicy(.regular)
        (NSApp.delegate as? AppDelegate)?.updateDockIcon()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }

    public func windowWillClose(_ notification: Notification) {
        // Return to menu bar accessory mode when the window is closed
        NSApp.setActivationPolicy(.accessory)
    }
}
