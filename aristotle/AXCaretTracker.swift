//
//  AXCaretTracker.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import ApplicationServices

public struct AXCaretTracker {
    public static func getCurrentCaretRect() -> NSRect {
        let systemWide = AXUIElementCreateSystemWide()
        
        var focusedElementValue: AnyObject?
        let focusedResult = AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &focusedElementValue)
        
        if focusedResult == .success, let focusedElement = focusedElementValue {
            let element = focusedElement as! AXUIElement
            
            var selectedRangeValue: AnyObject?
            let rangeResult = AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &selectedRangeValue)
            
            if rangeResult == .success, let selectedRange = selectedRangeValue {
                var boundsValue: AnyObject?
                let boundsResult = AXUIElementCopyParameterizedAttributeValue(
                    element,
                    kAXBoundsForRangeParameterizedAttribute as CFString,
                    selectedRange,
                    &boundsValue
                )
                
                if boundsResult == .success, let boundsVal = boundsValue {
                    var rect = CGRect.zero
                    if AXValueGetValue(boundsVal as! AXValue, .cgRect, &rect) {
                        if rect != .zero && !rect.isNull && !rect.isInfinite {
                            // Convert from Cocoa top-left screen coordinates if needed
                            // Note: Accessibility API returns (0,0) at top-left of main screen.
                            // AppKit NSScreen has (0,0) at bottom-left of primary screen.
                            let primaryScreenHeight = NSScreen.screens.first?.frame.height ?? 900
                            let flippedY = primaryScreenHeight - rect.origin.y - rect.height
                            return NSRect(x: rect.origin.x, y: flippedY, width: rect.width, height: rect.height)
                        }
                    }
                }
            }
            
            // If text range bounds fail, try element bounds
            var positionValue: AnyObject?
            var sizeValue: AnyObject?
            if AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &positionValue) == .success,
               AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeValue) == .success {
                var pos = CGPoint.zero
                var size = CGSize.zero
                if let posVal = positionValue as! AXValue?, AXValueGetValue(posVal, .cgPoint, &pos),
                   let sizeVal = sizeValue as! AXValue?, AXValueGetValue(sizeVal, .cgSize, &size) {
                    let primaryScreenHeight = NSScreen.screens.first?.frame.height ?? 900
                    let flippedY = primaryScreenHeight - pos.y - size.height
                    return NSRect(x: pos.x, y: flippedY + size.height - 20, width: 2, height: 20)
                }
            }
        }
        
        // Universal Fallback: Use mouse location
        let mouseLocation = NSEvent.mouseLocation
        return NSRect(x: mouseLocation.x, y: mouseLocation.y, width: 2, height: 18)
    }
}
