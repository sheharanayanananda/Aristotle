//
//  AXCaretTracker.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import ApplicationServices

public struct AXCaretTracker {
    /// Returns the caret rect for the given app PID in AppKit (flipped) screen coordinates.
    /// Returns nil if caret position cannot be determined reliably.
    public static func getCaretRect(forPID pid: pid_t) -> NSRect? {
        let appElement = AXUIElementCreateApplication(pid)

        // Activate enhanced AX for Chromium/Electron/Arc/Dia
        AXUIElementSetAttributeValue(appElement, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue)

        // Try via focused element of the application
        var focusedValue: AnyObject?
        if AXUIElementCopyAttributeValue(appElement, kAXFocusedUIElementAttribute as CFString, &focusedValue) == .success,
           let el = focusedValue as! AXUIElement? {
            if let rect = extractCaretRect(from: el) {
                return rect
            }
        }

        // Try via focused window → focused element
        var focusedWindowValue: AnyObject?
        if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &focusedWindowValue) == .success,
           let window = focusedWindowValue as! AXUIElement? {
            var windowFocusedValue: AnyObject?
            if AXUIElementCopyAttributeValue(window, kAXFocusedUIElementAttribute as CFString, &windowFocusedValue) == .success,
               let el = windowFocusedValue as! AXUIElement? {
                if let rect = extractCaretRect(from: el) {
                    return rect
                }
            }
            // Fallback: position near the focused window's top-left content area
            if let windowRect = getWindowRect(from: window) {
                return windowRect
            }
        }

        return nil
    }

    // MARK: - Private helpers

    private static func extractCaretRect(from element: AXUIElement) -> NSRect? {
        // Primary: parameterized bounds for the selected text range (insertion point)
        var selectedRangeValue: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &selectedRangeValue) == .success,
           let selectedRange = selectedRangeValue {
            var boundsValue: AnyObject?
            if AXUIElementCopyParameterizedAttributeValue(
                element,
                kAXBoundsForRangeParameterizedAttribute as CFString,
                selectedRange,
                &boundsValue
            ) == .success, let boundsVal = boundsValue {
                var cgRect = CGRect.zero
                if AXValueGetValue(boundsVal as! AXValue, .cgRect, &cgRect) {
                    // Validate: must be on-screen and not be a huge field-spanning rect
                    if cgRect.origin.x > 0 && cgRect.origin.y > 0 && cgRect.height > 0 && cgRect.width < 50 {
                        return flipToAppKit(cgRect)
                    }
                    // Even zero-width insertion point rects are valid if origin is reasonable
                    if cgRect.origin.x > 0 && cgRect.origin.y > 0 && cgRect.height > 2 && cgRect.height < 200 && cgRect.width == 0 {
                        // Insertion point: give it a minimal width so panel can anchor
                        var r = flipToAppKit(cgRect)
                        r.size.width = 1
                        return r
                    }
                }
            }
        }

        // Secondary: position + size of the focused element (small text fields only)
        var positionValue: AnyObject?
        var sizeValue: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionValue) == .success,
           AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeValue) == .success,
           let posVal = positionValue as! AXValue?,
           let sizeVal = sizeValue as! AXValue? {
            var pos = CGPoint.zero
            var size = CGSize.zero
            if AXValueGetValue(posVal, .cgPoint, &pos) && AXValueGetValue(sizeVal, .cgSize, &size) {
                // Only accept small-ish single-line text fields; reject large canvas areas
                if pos.x > 0 && pos.y > 0
                    && size.height >= 12 && size.height <= 60
                    && size.width > 20 && size.width < 800 {
                    let cgRect = CGRect(origin: pos, size: size)
                    return flipToAppKit(cgRect)
                }
            }
        }

        return nil
    }

    /// Fallback: position bar near the top-left of the focused window's content area
    private static func getWindowRect(from window: AXUIElement) -> NSRect? {
        var positionValue: AnyObject?
        var sizeValue: AnyObject?
        if AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue) == .success,
           AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success,
           let posVal = positionValue as! AXValue?,
           let sizeVal = sizeValue as! AXValue? {
            var pos = CGPoint.zero
            var size = CGSize.zero
            if AXValueGetValue(posVal, .cgPoint, &pos) && AXValueGetValue(sizeVal, .cgSize, &size) {
                // Position near the top of the window content area (below title bar ~28pt)
                let titleBarHeight: CGFloat = 28
                let cgRect = CGRect(x: pos.x + 20, y: pos.y + titleBarHeight, width: 1, height: 16)
                return flipToAppKit(cgRect)
            }
        }
        return nil
    }

    /// Converts a CG-space rect (origin top-left of primary screen, Y down) to AppKit space (Y up).
    private static func flipToAppKit(_ cgRect: CGRect) -> NSRect {
        let primaryScreenHeight = NSScreen.screens.first?.frame.height ?? 900
        let flippedY = primaryScreenHeight - cgRect.origin.y - cgRect.height
        return NSRect(
            x: cgRect.origin.x,
            y: flippedY,
            width: max(cgRect.width, 1),
            height: max(cgRect.height, 14)
        )
    }
}
