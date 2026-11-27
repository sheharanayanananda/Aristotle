//
//  GlobalEventTapManager.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import ApplicationServices
import OSLog

public final class GlobalEventTapManager {
    public static let shared = GlobalEventTapManager()
    private let logger = Logger(subsystem: "com.humanstudio.aristotle", category: "EventTap")

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    public private(set) var isCapturing = false
    private var searchBuffer = ""
    private var typedCount = 0
    private var currentCandidates: [SymbolItem] = []
    private var selectedIndex = 0
    private var startCaretRect: NSRect = .zero
    private var activeCaretRect: NSRect = .zero

    private init() {}

    public func start() {
        guard eventTap == nil else { return }

        let eventMask = (1 << CGEventType.keyDown.rawValue)

        let observer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                guard let refcon = refcon else { return Unmanaged.passRetained(event) }
                let manager = Unmanaged<GlobalEventTapManager>.fromOpaque(refcon).takeUnretainedValue()
                return manager.handleEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: observer
        ) else {
            logger.error("Failed to create CGEventTap. Ensure Accessibility permissions are granted.")
            return
        }

        self.eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        logger.info("GlobalEventTapManager successfully started.")
    }

    public func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            }
            eventTap = nil
            runLoopSource = nil
        }
        cancel()
    }

    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // Re-enable tap if system disabled it due to timeout
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passRetained(event)
        }

        guard type == .keyDown else {
            return Unmanaged.passRetained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags

        let hasOption = flags.contains(.maskAlternate)
        let hasCommand = flags.contains(.maskCommand)
        let hasControl = flags.contains(.maskControl)

        // 1. Detect Trigger Shortcut (Option + Space: keyCode 49)
        if !isCapturing && hasOption && !hasCommand && !hasControl && keyCode == 49 {
            DispatchQueue.main.async {
                self.startCapture()
            }
            return nil // Swallow Option+Space
        }

        // 2. Process keystrokes while capturing
        if isCapturing {
            // Cancel capture if Command or Control is pressed (user is performing a hotkey in the host app)
            if hasCommand || hasControl {
                DispatchQueue.main.async {
                    self.cancel()
                }
                return Unmanaged.passRetained(event)
            }

            // Escape (keyCode 53): Cancel capture without removing typed text
            if keyCode == 53 {
                DispatchQueue.main.async {
                    self.cancel()
                }
                return nil // Swallow Escape
            }

            // Return / Enter (keyCode 36)
            if keyCode == 36 {
                DispatchQueue.main.async {
                    self.commitTopOrSelected()
                }
                return nil // Swallow Enter
            }

            // Tab (keyCode 48) or Right Arrow (124)
            if keyCode == 48 || keyCode == 124 {
                DispatchQueue.main.async {
                    self.cycleSelection(forward: true)
                }
                return nil // Swallow Tab / Right Arrow
            }

            // Left Arrow (123)
            if keyCode == 123 {
                DispatchQueue.main.async {
                    self.cycleSelection(forward: false)
                }
                return nil // Swallow Left Arrow
            }

            // Space (keyCode 49)
            if keyCode == 49 {
                let commitOnSpace = UserDefaults.standard.bool(forKey: "Aristotle_CommitOnSpace")
                if (commitOnSpace || !searchBuffer.isEmpty) && !currentCandidates.isEmpty {
                    DispatchQueue.main.async {
                        self.commitTopOrSelected()
                    }
                    return nil // Swallow Space and commit
                } else {
                    // Empty buffer or no candidates: cancel and let space pass through
                    DispatchQueue.main.async {
                        self.cancel()
                    }
                    return Unmanaged.passRetained(event)
                }
            }

            // Number keys 1-9: Select candidate directly
            if !hasOption,
               let nsEvent = NSEvent(cgEvent: event),
               let chars = nsEvent.characters,
               let number = Int(chars),
               (1...9).contains(number) {
                if number - 1 < currentCandidates.count {
                    DispatchQueue.main.async {
                        self.commitIndex(number - 1)
                    }
                    return nil // Swallow candidate number selector
                }
            }

            // Backspace (keyCode 51)
            if keyCode == 51 {
                if typedCount > 0 {
                    DispatchQueue.main.async {
                        self.handleBackspace()
                    }
                    return Unmanaged.passRetained(event) // Pass through so host app deletes character
                } else {
                    DispatchQueue.main.async {
                        self.cancel()
                    }
                    return Unmanaged.passRetained(event) // Pass through to host app
                }
            }

            // Printable character input
            if let nsEvent = NSEvent(cgEvent: event),
               let chars = nsEvent.characters,
               !chars.isEmpty {
                let printable = chars.filter { !$0.isNewline }
                if !printable.isEmpty {
                    DispatchQueue.main.async {
                        self.appendCharacters(printable)
                    }
                    return Unmanaged.passRetained(event) // Pass through so host app displays character
                }
            }

            // Other keys (e.g. arrow up/down, etc.): cancel and pass through
            DispatchQueue.main.async {
                self.cancel()
            }
            return Unmanaged.passRetained(event)
        }

        return Unmanaged.passRetained(event)
    }

    // MARK: - State Management

    private func startCapture() {
        isCapturing = true
        searchBuffer = ""
        typedCount = 0
        selectedIndex = 0
        startCaretRect = AXCaretTracker.getCurrentCaretRect()
        activeCaretRect = startCaretRect
        currentCandidates = SymbolRegistry.shared.allSymbols
        updatePanels()
    }

    private func handleBackspace() {
        guard isCapturing else { return }
        if typedCount > 0 {
            typedCount -= 1
        }
        if !searchBuffer.isEmpty {
            searchBuffer.removeLast()
        }
        if searchBuffer.isEmpty {
            currentCandidates = SymbolRegistry.shared.allSymbols
        } else {
            currentCandidates = SymbolRegistry.shared.search(query: searchBuffer)
        }
        selectedIndex = 0
        updatePanels()
        scheduleCaretRefresh()
    }

    private func appendCharacters(_ chars: String) {
        guard isCapturing else { return }
        searchBuffer.append(chars)
        typedCount += chars.count
        selectedIndex = 0
        currentCandidates = SymbolRegistry.shared.search(query: searchBuffer)
        updatePanels()
        scheduleCaretRefresh()
    }

    private func scheduleCaretRefresh() {
        // Query caret position after host application has rendered the character
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.025) { [weak self] in
            guard let self = self, self.isCapturing else { return }
            let freshCaret = AXCaretTracker.getCurrentCaretRect()
            if freshCaret != .zero {
                self.activeCaretRect = freshCaret
                self.updatePanels()
            }
        }
    }

    private func cycleSelection(forward: Bool) {
        guard !currentCandidates.isEmpty else { return }
        let count = min(9, currentCandidates.count)
        if forward {
            selectedIndex = (selectedIndex + 1) % count
        } else {
            selectedIndex = (selectedIndex - 1 + count) % count
        }
        updatePanels()
    }

    private func commitTopOrSelected() {
        guard !currentCandidates.isEmpty, selectedIndex < currentCandidates.count else {
            cancel()
            return
        }
        commitIndex(selectedIndex)
    }

    public func commitIndex(_ index: Int) {
        guard index < currentCandidates.count else { return }
        let symbol = currentCandidates[index].symbol
        let countToErase = typedCount

        cancel()

        TextInsertionEngine.replace(typedCount: countToErase, with: symbol)
    }

    public func cancel() {
        isCapturing = false
        searchBuffer = ""
        typedCount = 0
        currentCandidates = []
        selectedIndex = 0
        CandidatePanel.shared.hide()
        InlineHighlightPanel.shared.hide()
    }

    private func updatePanels() {
        guard isCapturing, !currentCandidates.isEmpty else {
            CandidatePanel.shared.hide()
            InlineHighlightPanel.shared.hide()
            return
        }

        CandidatePanel.shared.update(
            candidates: currentCandidates,
            selectedIndex: selectedIndex,
            caretRect: activeCaretRect,
            onSelect: { [weak self] index in
                self?.commitIndex(index)
            }
        )

        updateHighlight()
    }

    private func updateHighlight() {
        guard isCapturing else {
            InlineHighlightPanel.shared.hide()
            return
        }

        let highlightRect: NSRect
        if typedCount > 0 {
            let minX = min(startCaretRect.origin.x, activeCaretRect.origin.x)
            let maxX = max(startCaretRect.origin.x + startCaretRect.width, activeCaretRect.origin.x + activeCaretRect.width)
            let estimatedWidth = CGFloat(typedCount) * 8.5
            let effectiveWidth = max(maxX - minX, estimatedWidth)
            let height = max(startCaretRect.height, activeCaretRect.height, 16.0)
            let y = min(startCaretRect.origin.y, activeCaretRect.origin.y)

            highlightRect = NSRect(
                x: startCaretRect.origin.x - 1,
                y: y - 1,
                width: effectiveWidth + 2,
                height: height + 2
            )
        } else {
            highlightRect = NSRect(
                x: startCaretRect.origin.x - 1,
                y: startCaretRect.origin.y - 1,
                width: max(startCaretRect.width, 3),
                height: max(startCaretRect.height, 16) + 2
            )
        }

        InlineHighlightPanel.shared.update(rect: highlightRect)
    }
}
