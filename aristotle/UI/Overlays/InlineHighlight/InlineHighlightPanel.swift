//
//  InlineHighlightPanel.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import SwiftUI

public final class InlineHighlightPanel: NSPanel {
    public static let shared = InlineHighlightPanel()

    private var hostingView: NSHostingView<InlineHighlightView>?

    private init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 100, height: 20),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )

        self.level = .floating
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.isMovable = false
        self.isMovableByWindowBackground = false
        self.ignoresMouseEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]

        let view = InlineHighlightView()
        let hosting = NSHostingView(rootView: view)
        self.contentView = hosting
        self.hostingView = hosting
    }

    public func update(rect: NSRect?) {
        guard let rect = rect, rect.width > 0 && rect.height > 0 else {
            hide()
            return
        }
        self.setFrame(rect, display: true)
        self.orderFront(nil)
    }

    public func hide() {
        self.orderOut(nil)
    }
}

struct InlineHighlightView: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(AcademiaTheme.highlightSelection)

            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(AcademiaTheme.accent.opacity(0.85))
                .frame(height: 1.5)
                .padding(.horizontal, 1)
        }
    }
}
