//
//  CandidatePanel.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import SwiftUI

/// Custom NSHostingView that accepts first mouse click immediately in non-activating panels
private final class ClickableHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }
}

public final class CandidatePanel: NSPanel {
    public static let shared = CandidatePanel()

    private var hostingView: ClickableHostingView<CandidateBarView>?

    private init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 240, height: 48),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )

        self.level = .popUpMenu
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.isMovable = false
        self.isMovableByWindowBackground = false
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
    }

    public func update(candidates: [SymbolItem], selectedIndex: Int, caretRect: NSRect?, onSelect: ((Int) -> Void)? = nil) {
        guard !candidates.isEmpty else {
            hide()
            return
        }

        let barView = CandidateBarView(candidates: candidates, selectedIndex: selectedIndex, onSelect: onSelect)

        if let existingHosting = hostingView {
            existingHosting.rootView = barView
        } else {
            let newHosting = ClickableHostingView(rootView: barView)
            self.contentView = newHosting
            self.hostingView = newHosting
        }

        guard let host = hostingView else { return }
        let fittingSize = host.fittingSize

        // Find the screen containing the caret or fallback to main screen
        let referencePoint = caretRect?.origin ?? (NSScreen.main?.frame.origin ?? .zero)
        let screen = NSScreen.screens.first { $0.frame.contains(referencePoint) }
            ?? NSScreen.main
            ?? NSScreen.screens.first

        let screenVisibleFrame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var targetX: CGFloat
        var targetY: CGFloat

        if let caret = caretRect {
            // Center horizontally above caret
            targetX = caret.origin.x + (caret.size.width / 2.0) - (fittingSize.width / 2.0)
            
            // Position directly above caret by 2 points (closer than before)
            targetY = caret.origin.y + caret.size.height + 2

            // If placed above the top of the visible screen, place just below the caret
            if targetY + fittingSize.height > screenVisibleFrame.maxY {
                targetY = max(screenVisibleFrame.minY, caret.origin.y - fittingSize.height - 2)
            }
        } else {
            // When caret is not available (e.g. canvas Google Docs), position at center-top of active screen
            targetX = screenVisibleFrame.midX - (fittingSize.width / 2.0)
            targetY = screenVisibleFrame.maxY - fittingSize.height - 70
        }

        // Clamp horizontally within screen visible frame
        targetX = max(screenVisibleFrame.minX + 8, min(targetX, screenVisibleFrame.maxX - fittingSize.width - 8))

        self.setFrame(NSRect(x: targetX, y: targetY, width: fittingSize.width, height: fittingSize.height), display: true)
        self.orderFront(nil)
    }

    public func hide() {
        self.orderOut(nil)
    }
}
