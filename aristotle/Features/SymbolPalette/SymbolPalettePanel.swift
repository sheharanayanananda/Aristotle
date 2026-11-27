//
//  SymbolPalettePanel.swift
//  Aristotle
//

import Cocoa
import SwiftUI

/// Custom NSHostingView that accepts first mouse click immediately and never steals clicks for window dragging.
private final class ClickableHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
}

public final class SymbolPalettePanel: NSPanel, NSWindowDelegate {
    public static let shared = SymbolPalettePanel()

    public let viewModel = SymbolPaletteViewModel()
    private var hostingView: ClickableHostingView<SymbolPaletteView>?
    private var localKeyMonitor: Any?
    private var previousApp: NSRunningApplication?
    private var isProgrammaticFrameUpdate = false

    // 1:1 Screen-space drag state
    private var dragStartMouse: NSPoint?
    private var dragStartOrigin: NSPoint?
    private var lastSnappedX: CGFloat?
    private var lastSnappedY: CGFloat?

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
        let paletteView = SymbolPaletteView(
            viewModel: viewModel,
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
        let hosting = ClickableHostingView(rootView: paletteView)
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
        let frontApp = NSWorkspace.shared.frontmostApplication
        if frontApp?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontApp
        }

        viewModel.reset()
        updatePanelFrame()

        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        installLocalKeyMonitor()
    }

    public func dismiss(restorePreviousApp: Bool) {
        endHeaderDrag()
        removeLocalKeyMonitor()
        self.orderOut(nil)
        if restorePreviousApp {
            previousApp?.activate()
        }
        previousApp = nil
    }

    // MARK: - 1:1 Screen-Space Drag & Magnetic Snapping

    public func beginHeaderDrag() {
        guard dragStartMouse == nil else { return }
        dragStartMouse = NSEvent.mouseLocation
        dragStartOrigin = self.frame.origin
        lastSnappedX = nil
        lastSnappedY = nil

        let visibleFrame = (self.screen ?? screenForActiveContext())?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        SnapGuideOverlay.shared.show(on: visibleFrame, snappedX: nil, snappedY: nil)
    }

    public func updateHeaderDrag() {
        if dragStartMouse == nil {
            beginHeaderDrag()
        }
        guard let startMouse = dragStartMouse, let startOrigin = dragStartOrigin else { return }

        let currentMouse = NSEvent.mouseLocation
        let rawOrigin = NSPoint(
            x: startOrigin.x + (currentMouse.x - startMouse.x),
            y: startOrigin.y + (currentMouse.y - startMouse.y)
        )

        let visibleFrame = screenForPoint(currentMouse)?.visibleFrame
            ?? self.screen?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let panelSize = self.frame.size
        let snapThreshold: CGFloat = 12
        let margin: CGFloat = 24

        var finalX = rawOrigin.x
        var finalY = rawOrigin.y
        var snappedXGuide: CGFloat? = nil
        var snappedYGuide: CGFloat? = nil

        let rawCenterX = rawOrigin.x + panelSize.width / 2
        if abs(rawCenterX - visibleFrame.midX) <= snapThreshold {
            finalX = visibleFrame.midX - panelSize.width / 2
            snappedXGuide = visibleFrame.midX
        } else if abs(rawOrigin.x - (visibleFrame.minX + margin)) <= snapThreshold {
            finalX = visibleFrame.minX + margin
            snappedXGuide = visibleFrame.minX + margin
        } else if abs((rawOrigin.x + panelSize.width) - (visibleFrame.maxX - margin)) <= snapThreshold {
            finalX = visibleFrame.maxX - margin - panelSize.width
            snappedXGuide = visibleFrame.maxX - margin
        }

        let rawTopY = rawOrigin.y + panelSize.height
        let rawCenterY = rawOrigin.y + panelSize.height / 2
        let upperThirdTopY = visibleFrame.maxY - (visibleFrame.height * 0.22)

        if abs(rawTopY - upperThirdTopY) <= snapThreshold {
            finalY = upperThirdTopY - panelSize.height
            snappedYGuide = upperThirdTopY
        } else if abs(rawCenterY - visibleFrame.midY) <= snapThreshold {
            finalY = visibleFrame.midY - panelSize.height / 2
            snappedYGuide = visibleFrame.midY
        } else if abs(rawTopY - (visibleFrame.maxY - margin)) <= snapThreshold {
            finalY = visibleFrame.maxY - margin - panelSize.height
            snappedYGuide = visibleFrame.maxY - margin
        } else if abs(rawOrigin.y - (visibleFrame.minY + margin)) <= snapThreshold {
            finalY = visibleFrame.minY + margin
            snappedYGuide = visibleFrame.minY + margin
        }

        if (snappedXGuide != nil && snappedXGuide != lastSnappedX) ||
           (snappedYGuide != nil && snappedYGuide != lastSnappedY) {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
        lastSnappedX = snappedXGuide
        lastSnappedY = snappedYGuide

        finalX = max(visibleFrame.minX + 4, min(finalX, visibleFrame.maxX - panelSize.width - 4))
        finalY = max(visibleFrame.minY + 4, min(finalY, visibleFrame.maxY - panelSize.height - 4))

        self.setFrameOrigin(NSPoint(x: finalX, y: finalY))
        SnapGuideOverlay.shared.show(on: visibleFrame, snappedX: snappedXGuide, snappedY: snappedYGuide)
    }

    public func endHeaderDrag() {
        guard dragStartMouse != nil else { return }
        dragStartMouse = nil
        dragStartOrigin = nil
        lastSnappedX = nil
        lastSnappedY = nil
        SnapGuideOverlay.shared.hide()
        PalettePositionStore.save(frame: self.frame)
    }

    public func resetPosition() {
        PalettePositionStore.reset()
    }

    // MARK: - Window Delegate

    public func windowDidResignKey(_ notification: Notification) {
        guard self.isVisible else { return }
        let screenshotUIActive = !NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.apple.screencaptureui"
        ).isEmpty
        if screenshotUIActive { return }

        dismiss(restorePreviousApp: false)
    }

    public func windowDidMove(_ notification: Notification) {
        guard !isProgrammaticFrameUpdate, self.isVisible else { return }
        PalettePositionStore.save(frame: self.frame)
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

            if keyCode == 53 {
                let screenshotUIActive = !NSRunningApplication.runningApplications(
                    withBundleIdentifier: "com.apple.screencaptureui"
                ).isEmpty
                if screenshotUIActive { return event }
                self.dismiss(restorePreviousApp: true)
                return nil
            }

            if keyCode == 36 {
                self.commitSelected()
                return nil
            }

            if keyCode == 126 || (keyCode == 48 && hasShift) {
                self.viewModel.moveSelection(delta: -1)
                return nil
            }

            if keyCode == 125 || keyCode == 48 {
                self.viewModel.moveSelection(delta: 1)
                return nil
            }

            if keyCode == 49 && !flags.contains(.option) {
                if !self.viewModel.query.isEmpty && !self.viewModel.candidates.isEmpty {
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

    private func commitSelected() {
        guard !viewModel.candidates.isEmpty, viewModel.selectedIndex < viewModel.candidates.count else {
            dismiss(restorePreviousApp: true)
            return
        }
        commitIndex(viewModel.selectedIndex)
    }

    public func commitIndex(_ index: Int) {
        guard index < viewModel.candidates.count else { return }
        let symbol = viewModel.candidates[index].symbol
        let targetApp = previousApp

        dismiss(restorePreviousApp: false)
        targetApp?.activate()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            UnicodeTextInserter.insert(symbol: symbol)
        }
    }

    public func copyIndex(_ index: Int) {
        guard index < viewModel.candidates.count else { return }
        UnicodeTextInserter.copyToClipboard(viewModel.candidates[index].symbol)
    }

    // MARK: - Positioning

    public func updatePanelFrame() {
        guard let host = hostingView else { return }
        let targetFrame = PalettePositionStore.resolveFrame(for: host.fittingSize, activeScreen: screenForActiveContext())

        isProgrammaticFrameUpdate = true
        self.setFrame(targetFrame, display: true)
        isProgrammaticFrameUpdate = false
    }

    private func screenForActiveContext() -> NSScreen? {
        screenForPoint(NSEvent.mouseLocation) ?? NSScreen.main ?? NSScreen.screens.first
    }

    private func screenForPoint(_ point: NSPoint) -> NSScreen? {
        NSScreen.screens.first { $0.frame.contains(point) }
    }
}
