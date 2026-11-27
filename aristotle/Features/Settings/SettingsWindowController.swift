//
//  SettingsWindowController.swift
//  Aristotle
//

import Cocoa
import SwiftUI

@MainActor
public final class SettingsWindowController: NSObject, NSWindowDelegate {
    public static let shared = SettingsWindowController()

    private var window: NSWindow?

    private override init() {
        super.init()
    }

    public func showWindow() {
        if window == nil {
            let hostingController = NSHostingController(rootView: SettingsWindowView())
            let newWindow = NSWindow(contentViewController: hostingController)
            newWindow.title = "Aristotle"
            let windowSize = NSSize(width: 760, height: 500)
            newWindow.setContentSize(windowSize)
            newWindow.minSize = windowSize
            newWindow.maxSize = windowSize
            newWindow.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
            newWindow.collectionBehavior.insert(.fullScreenNone)
            newWindow.standardWindowButton(.zoomButton)?.isEnabled = false

            let toolbar = NSToolbar(identifier: "AristotleSettingsToolbar")
            newWindow.toolbar = toolbar
            newWindow.toolbarStyle = .unified
            newWindow.titleVisibility = .hidden
            newWindow.titlebarAppearsTransparent = true

            newWindow.isReleasedWhenClosed = false
            newWindow.delegate = self
            newWindow.center()
            self.window = newWindow
        }

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }

    public func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
