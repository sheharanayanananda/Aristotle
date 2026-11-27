//
//  AppDelegate.swift
//  Aristotle
//

import Cocoa
import CoreText
import OSLog

public class AppDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "com.humanstudio.aristotle", category: "AppDelegate")
    private var backgroundActivity: NSObjectProtocol?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        logger.info("Aristotle launching...")

        // Prevent macOS App Nap from throttling the background RunLoop and CGEventTap
        backgroundActivity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Global Option+Space hotkey monitoring"
        )

        registerCustomFonts()

        if AccessibilityService.isTrusted(prompt: true) {
            logger.info("Accessibility permissions verified: Trusted.")
        } else {
            logger.warning("Accessibility permissions not yet granted. Prompting user.")
        }

        HotkeyMonitor.shared.start()
    }

    public func applicationWillTerminate(_ notification: Notification) {
        HotkeyMonitor.shared.stop()
        if let activity = backgroundActivity {
            ProcessInfo.processInfo.endActivity(activity)
            backgroundActivity = nil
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
