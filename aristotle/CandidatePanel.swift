//
//  CandidatePanel.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import SwiftUI

public final class CandidatePanel: NSPanel {
    public static let shared = CandidatePanel()

    private var hostingView: NSHostingView<CandidateBarView>?

    private init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 280, height: 60),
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
        self.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
    }

    public func update(candidates: [SymbolItem], selectedIndex: Int, caretRect: NSRect, onSelect: ((Int) -> Void)? = nil) {
        guard !candidates.isEmpty else {
            hide()
            return
        }

        let barView = CandidateBarView(candidates: candidates, selectedIndex: selectedIndex, onSelect: onSelect)

        if let existingHosting = hostingView {
            existingHosting.rootView = barView
        } else {
            let newHosting = NSHostingView(rootView: barView)
            self.contentView = newHosting
            self.hostingView = newHosting
        }

        guard let host = hostingView else { return }
        let fittingSize = host.fittingSize

        // Find the screen containing the caret or fallback to main screen
        let screen = NSScreen.screens.first { $0.frame.contains(caretRect.origin) }
            ?? NSScreen.main
            ?? NSScreen.screens.first

        let screenVisibleFrame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        // Center horizontally above caret
        var targetX = caretRect.origin.x + (caretRect.size.width / 2.0) - (fittingSize.width / 2.0)
        
        // Position vertically above caret by default
        var targetY = caretRect.origin.y + caretRect.size.height + 8

        // If placed above the top of the screen, place below the caret
        if targetY + fittingSize.height > screenVisibleFrame.maxY {
            targetY = max(screenVisibleFrame.minY, caretRect.origin.y - fittingSize.height - 8)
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
