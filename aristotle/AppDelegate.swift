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

    public func applicationDidFinishLaunching(_ notification: Notification) {
        logger.info("Aristotle launching...")

        registerCustomFonts()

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
        GlobalEventTapManager.shared.stop()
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
