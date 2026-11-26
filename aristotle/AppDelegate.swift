//
//  AppDelegate.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import ApplicationServices
import CoreText
import OSLog

public class AppDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "com.humanstudio.aristotle", category: "AppDelegate")
    private var appearanceObserver: NSKeyValueObservation?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        logger.info("Aristotle launching...")

        registerCustomFonts()
        updateDockIcon()

        appearanceObserver = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.updateDockIcon()
            }
        }

        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateDockIcon()
        }

        // Check Accessibility Trust
        let isTrusted = AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary)

        if isTrusted {
            logger.info("Accessibility permissions verified: Trusted.")
        } else {
            logger.warning("Accessibility permissions not yet granted. Prompting user.")
        }

        // Start Global Event Tap
        GlobalEventTapManager.shared.start()
        logger.info("Aristotle background assistant active and listening for Option + Space.")
    }

    public func applicationWillTerminate(_ notification: Notification) {
        appearanceObserver?.invalidate()
        DistributedNotificationCenter.default().removeObserver(self)
        GlobalEventTapManager.shared.stop()
    }

    public func updateDockIcon() {
        let isDark: Bool = {
            if let style = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") {
                return style.lowercased() == "dark"
            }
            return NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        }()

        let iconName = isDark ? "DockIconDark" : "DockIconLight"
        if let image = NSImage(named: iconName) {
            NSApp.applicationIconImage = image
            NSApp.dockTile.display()
            logger.info("Updated Dock icon to: \(iconName) (isDark: \(isDark))")
        }
    }

    private func registerCustomFonts() {
        let possibleURLs = [
            Bundle.main.url(forResource: "Lora", withExtension: "ttf"),
            Bundle.main.url(forResource: "Lora", withExtension: "ttf", subdirectory: "Fonts"),
            Bundle.main.url(forResource: "Lora", withExtension: "ttf", subdirectory: "Resources/Fonts")
        ]
        for url in possibleURLs.compactMap({ $0 }) {
            var error: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                logger.info("Successfully registered font: \(url.lastPathComponent)")
                return
            }
        }
    }
}
