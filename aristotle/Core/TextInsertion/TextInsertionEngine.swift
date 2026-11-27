//
//  TextInsertionEngine.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import ApplicationServices

public struct TextInsertionEngine {
    public static func replace(typedCount: Int, with symbol: String) {
        if typedCount > 0 {
            let source = CGEventSource(stateID: .combinedSessionState)
            let deleteKeyCode: CGKeyCode = 51 // Backspace
            for _ in 0..<typedCount {
                if let down = CGEvent(keyboardEventSource: source, virtualKey: deleteKeyCode, keyDown: true),
                   let up = CGEvent(keyboardEventSource: source, virtualKey: deleteKeyCode, keyDown: false) {
                    down.post(tap: .cghidEventTap)
                    up.post(tap: .cghidEventTap)
                }
            }
            // Small pause to allow host application to process backspaces before paste
            usleep(25_000) // 25ms
        }
        insert(symbol: symbol)
    }

    public static func insert(symbol: String) {
        let pasteboard = NSPasteboard.general
        
        // 1. Preserve existing pasteboard contents
        let previousString = pasteboard.string(forType: .string)
        
        // 2. Set new symbol
        pasteboard.clearContents()
        pasteboard.setString(symbol, forType: .string)
        
        // 3. Post Command + V keystrokes
        let source = CGEventSource(stateID: .combinedSessionState)
        let vKeyCode: CGKeyCode = 9 // Key code for 'v'
        
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false) else {
            return
        }
        
        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand
        
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
        
        // 4. Restore previous clipboard content after paste has registered
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            if let previous = previousString {
                pasteboard.clearContents()
                pasteboard.setString(previous, forType: .string)
            }
        }
    }
}
