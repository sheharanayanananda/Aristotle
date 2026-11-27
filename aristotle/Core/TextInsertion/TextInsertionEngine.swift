//
//  TextInsertionEngine.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import ApplicationServices

public struct TextInsertionEngine {
    /// Inserts the symbol directly into the focused app using CGEventKeyboardSetUnicodeString.
    /// Never touches the user's system clipboard (NSPasteboard.general).
    public static func insert(symbol: String) {
        let utf16 = Array(symbol.utf16)
        guard !utf16.isEmpty else { return }

        let source = CGEventSource(stateID: .hidSystemState)
        if let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
           let up = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) {
            down.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
            up.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
            down.post(tap: .cgSessionEventTap)
            up.post(tap: .cgSessionEventTap)
        }
    }

    /// Explicitly copies a symbol to the system clipboard (used only by the row Copy button).
    public static func copyToClipboard(_ symbol: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(symbol, forType: .string)
    }
}
