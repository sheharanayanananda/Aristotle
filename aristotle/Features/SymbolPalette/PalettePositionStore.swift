//
//  PalettePositionStore.swift
//  Aristotle
//

import Cocoa

public enum PalettePositionStore {
    private static let savedXKey = "Aristotle_PanelOriginX"
    private static let savedTopYKey = "Aristotle_PanelTopY"
    private static let hasSavedPositionKey = "Aristotle_HasSavedPosition"

    public static func save(frame: NSRect) {
        UserDefaults.standard.set(Double(frame.origin.x), forKey: savedXKey)
        UserDefaults.standard.set(Double(frame.maxY), forKey: savedTopYKey)
        UserDefaults.standard.set(true, forKey: hasSavedPositionKey)
    }

    public static func reset() {
        UserDefaults.standard.removeObject(forKey: savedXKey)
        UserDefaults.standard.removeObject(forKey: savedTopYKey)
        UserDefaults.standard.set(false, forKey: hasSavedPositionKey)
    }

    public static func resolveFrame(for size: NSSize, activeScreen: NSScreen?) -> NSRect {
        let visibleFrame = activeScreen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var targetX: CGFloat
        var targetTopY: CGFloat

        if UserDefaults.standard.bool(forKey: hasSavedPositionKey) {
            targetX = CGFloat(UserDefaults.standard.double(forKey: savedXKey))
            targetTopY = CGFloat(UserDefaults.standard.double(forKey: savedTopYKey))

            let savedPoint = NSPoint(x: targetX + size.width / 2, y: targetTopY - 20)
            let containingScreen = NSScreen.screens.first { $0.visibleFrame.contains(savedPoint) }
            let clampFrame = containingScreen?.visibleFrame ?? visibleFrame

            targetX = max(clampFrame.minX + 8, min(targetX, clampFrame.maxX - size.width - 8))
            targetTopY = max(clampFrame.minY + size.height + 8, min(targetTopY, clampFrame.maxY - 8))
        } else {
            targetX = visibleFrame.midX - (size.width / 2.0)
            targetTopY = visibleFrame.maxY - (visibleFrame.height * 0.22)
        }

        return NSRect(x: targetX, y: targetTopY - size.height, width: size.width, height: size.height)
    }
}
