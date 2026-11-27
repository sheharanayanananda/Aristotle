//
//  CandidatePanel.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import Combine
import SwiftUI

public final class PaletteState: ObservableObject {
    @Published public var query: String = "" {
        didSet {
            if query != oldValue {
                refreshCandidates()
            }
        }
    }
    @Published public var candidates: [SymbolItem] = []
    @Published public var selectedIndex: Int = 0
    @Published public var openNonce: Int = 0

    public func reset() {
        query = ""
        selectedIndex = 0
        candidates = Array(SymbolRegistry.shared.allSymbols.prefix(50))
        openNonce += 1
    }

    public func refreshCandidates() {
        if query.isEmpty {
            candidates = Array(SymbolRegistry.shared.allSymbols.prefix(50))
        } else {
            candidates = SymbolRegistry.shared.search(query: query, limit: 50)
        }
        selectedIndex = 0
    }
}

/// Custom NSHostingView that accepts first mouse click immediately and never steals clicks for window dragging.
private final class ClickableHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }

    override var mouseDownCanMoveWindow: Bool {
        return false
    }
}

public final class CandidatePanel: NSPanel, NSWindowDelegate {
    public static let shared = CandidatePanel()

    public let state = PaletteState()
    private var hostingView: ClickableHostingView<CandidateBarView>?
    private var localKeyMonitor: Any?
    private var previousApp: NSRunningApplication?
    private var isProgrammaticFrameUpdate = false

    private let savedXKey = "Aristotle_PanelOriginX"
    private let savedTopYKey = "Aristotle_PanelTopY"
    private let hasSavedPositionKey = "Aristotle_HasSavedPosition"

    private init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 320),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.level = .popUpMenu
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.isMovable = true
        self.isMovableByWindowBackground = false
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        self.delegate = self

        setupHostingView()
    }

    public override var canBecomeKey: Bool { true }
    public override var canBecomeMain: Bool { true }

    private func setupHostingView() {
        let barView = CandidateBarView(
            state: state,
            onSelect: { [weak self] index in
                self?.commitIndex(index)
            },
            onCopy: { [weak self] index in
                self?.copyIndex(index)
            },
            onCancel: { [weak self] in
                self?.dismiss(restorePreviousApp: true)
            }
        )
        let hosting = ClickableHostingView(rootView: barView)
        self.contentView = hosting
        self.hostingView = hosting
    }

    // MARK: - Open / Close / Toggle

    public func toggle() {
        if self.isVisible {
            dismiss(restorePreviousApp: true)
        } else {
            open()
        }
    }

    public func open() {
        // Remember the active app so we can hand focus back cleanly on commit or cancel
        let frontApp = NSWorkspace.shared.frontmostApplication
        if frontApp?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontApp
        }

        state.reset()
        updatePanelFrame()

        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        installLocalKeyMonitor()
    }

    public func dismiss(restorePreviousApp: Bool) {
        removeLocalKeyMonitor()
        self.orderOut(nil)
        if restorePreviousApp {
            previousApp?.activate()
        }
        previousApp = nil
    }

    public func hide() {
        dismiss(restorePreviousApp: false)
    }

    // MARK: - Window Delegate

    public func windowDidResignKey(_ notification: Notification) {
        guard self.isVisible else { return }
        // Do not dismiss while macOS screenshot UI is active
        let screenshotUIActive = !NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.apple.screencaptureui"
        ).isEmpty
        if screenshotUIActive { return }

        dismiss(restorePreviousApp: false)
    }

    public func windowDidMove(_ notification: Notification) {
        guard !isProgrammaticFrameUpdate, self.isVisible else { return }
        UserDefaults.standard.set(Double(self.frame.origin.x), forKey: savedXKey)
        UserDefaults.standard.set(Double(self.frame.maxY), forKey: savedTopYKey)
        UserDefaults.standard.set(true, forKey: hasSavedPositionKey)
    }

    public func resetPosition() {
        UserDefaults.standard.removeObject(forKey: savedXKey)
        UserDefaults.standard.removeObject(forKey: savedTopYKey)
        UserDefaults.standard.set(false, forKey: hasSavedPositionKey)
    }

    // MARK: - Local Keyboard Navigation

    private func installLocalKeyMonitor() {
        removeLocalKeyMonitor()
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, self.isVisible, event.window === self else {
                return event
            }

            let keyCode = event.keyCode
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let hasShift = flags.contains(.shift)

            // Escape (53)
            if keyCode == 53 {
                let screenshotUIActive = !NSRunningApplication.runningApplications(
                    withBundleIdentifier: "com.apple.screencaptureui"
                ).isEmpty
                if screenshotUIActive {
                    return event
                }
                self.dismiss(restorePreviousApp: true)
                return nil
            }

            // Return / Enter (36)
            if keyCode == 36 {
                self.commitSelected()
                return nil
            }

            // Up Arrow (126) or Shift+Tab (48 + shift)
            if keyCode == 126 || (keyCode == 48 && hasShift) {
                self.moveSelection(delta: -1)
                return nil
            }

            // Down Arrow (125) or Tab (48)
            if keyCode == 125 || keyCode == 48 {
                self.moveSelection(delta: 1)
                return nil
            }

            // Space (49): always commit top/selected match when a query is typed
            if keyCode == 49 && !flags.contains(.option) {
                if !self.state.query.isEmpty && !self.state.candidates.isEmpty {
                    self.commitSelected()
                } else {
                    self.dismiss(restorePreviousApp: true)
                }
                return nil
            }

            return event
        }
    }

    private func removeLocalKeyMonitor() {
        if let monitor = localKeyMonitor {
            NSEvent.removeMonitor(monitor)
            localKeyMonitor = nil
        }
    }

    // MARK: - Actions

    private func moveSelection(delta: Int) {
        guard !state.candidates.isEmpty else { return }
        let next = state.selectedIndex + delta
        if next >= 0 && next < state.candidates.count {
            state.selectedIndex = next
        }
    }

    private func commitSelected() {
        guard !state.candidates.isEmpty, state.selectedIndex < state.candidates.count else {
            dismiss(restorePreviousApp: true)
            return
        }
        commitIndex(state.selectedIndex)
    }

    public func commitIndex(_ index: Int) {
        guard index < state.candidates.count else { return }
        let symbol = state.candidates[index].symbol
        let targetApp = previousApp

        dismiss(restorePreviousApp: false)
        targetApp?.activate()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            TextInsertionEngine.insert(symbol: symbol)
        }
    }

    public func copyIndex(_ index: Int) {
        guard index < state.candidates.count else { return }
        let symbol = state.candidates[index].symbol
        TextInsertionEngine.copyToClipboard(symbol)
    }

    // MARK: - Positioning

    public func updatePanelFrame() {
        guard let host = hostingView else { return }
        let fittingSize = host.fittingSize
        let targetFrame = resolveFrame(for: fittingSize)

        isProgrammaticFrameUpdate = true
        self.setFrame(targetFrame, display: true)
        isProgrammaticFrameUpdate = false
    }

    private func resolveFrame(for size: NSSize) -> NSRect {
        let activeScreen = screenForActiveContext()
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
            // Default Raycast/Spotlight muscle-memory position: horizontally centered, ~22% from top
            targetX = visibleFrame.midX - (size.width / 2.0)
            targetTopY = visibleFrame.maxY - (visibleFrame.height * 0.22)
        }

        let targetY = targetTopY - size.height
        return NSRect(x: targetX, y: targetY, width: size.width, height: size.height)
    }

    private func screenForActiveContext() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(mouseLocation) }) {
            return screen
        }
        return NSScreen.main ?? NSScreen.screens.first
    }
}
