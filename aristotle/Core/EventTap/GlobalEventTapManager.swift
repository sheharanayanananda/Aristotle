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
    private var startCaretRect: NSRect? = nil
    private var capturingPID: pid_t = 0

    private init() {
        setupWorkspaceObservers()
    }

    private func setupWorkspaceObservers() {
        let center = NSWorkspace.shared.notificationCenter
        // Cancel only when the app that was BEING typed into deactivates (user switched away from it).
        // Do NOT observe didActivateApplication — that fires for Aristotle itself or the screencap preview
        // and would incorrectly dismiss the bar.
        center.addObserver(
            forName: NSWorkspace.didDeactivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let self = self, self.isCapturing else { return }
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            // Only cancel if the app that deactivated is the one we were capturing input from
            if app.processIdentifier == self.capturingPID {
                self.cancel()
            }
        }
    }

    public func start() {
        guard eventTap == nil else { return }

        let eventMask = (1 << CGEventType.keyDown.rawValue) |
                        (1 << CGEventType.leftMouseDown.rawValue) |
                        (1 << CGEventType.rightMouseDown.rawValue) |
                        (1 << CGEventType.otherMouseDown.rawValue)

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

        // Handle mouse click outside: dismiss Aristotle if user clicks elsewhere
        if type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown {
            if isCapturing {
                let location = event.location
                let primaryScreenHeight = NSScreen.screens.first?.frame.height ?? 900
                let flippedClickPoint = NSPoint(x: location.x, y: primaryScreenHeight - location.y)

                // If click is on the CandidatePanel, let it pass to the panel for candidate selection
                if CandidatePanel.shared.frame.contains(flippedClickPoint) {
                    return Unmanaged.passRetained(event)
                }

                // Clicked outside CandidatePanel: dismiss capture and pass click through
                DispatchQueue.main.async {
                    self.cancel()
                }
            }
            return Unmanaged.passRetained(event)
        }

        guard type == .keyDown else {
            return Unmanaged.passRetained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags

        let hasOption  = flags.contains(.maskAlternate)
        let hasCommand = flags.contains(.maskCommand)
        let hasControl = flags.contains(.maskControl)
        let hasShift   = flags.contains(.maskShift)

        // 1. Detect Trigger Shortcut (Option + Space: keyCode 49)
        //    Capture the PID + caret synchronously here (in the event-tap thread) so we have
        //    the right target app before anything else changes focus.
        if !isCapturing && hasOption && !hasCommand && !hasControl && keyCode == 49 {
            // Grab the frontmost app PID right now, before async dispatch
            let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0
            let caretRect = pid > 0 ? AXCaretTracker.getCaretRect(forPID: pid) : nil
            DispatchQueue.main.async {
                self.startCapture(pid: pid, caretRect: caretRect)
            }
            return nil // Swallow Option+Space
        }

        // 2. Process keystrokes while capturing
        if isCapturing {
            // Cancel capture if Command or Control is pressed —
            // BUT let macOS screenshot shortcuts (Cmd+Shift+3/4/5/6) pass through WITHOUT cancelling
            if hasCommand || hasControl {
                // Screenshot key codes: 3→20, 4→21, 5→23, 6→22 (US layout)
                let screenshotKeyCodes: [Int64] = [20, 21, 22, 23]
                if hasCommand && hasShift && screenshotKeyCodes.contains(keyCode) {
                    // Let the screenshot shortcut through; keep Aristotle active
                    return Unmanaged.passRetained(event)
                }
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

            // Other keys (e.g. arrow up/down): cancel and pass through
            DispatchQueue.main.async {
                self.cancel()
            }
            return Unmanaged.passRetained(event)
        }

        return Unmanaged.passRetained(event)
    }

    // MARK: - State Management

    /// Start capture. PID and initial caret rect are captured synchronously in the event tap
    /// and passed here so we have the correct source app even if focus shifts before async runs.
    private func startCapture(pid: pid_t, caretRect: NSRect?) {
        isCapturing = true
        searchBuffer = ""
        typedCount = 0
        selectedIndex = 0
        capturingPID = pid
        // Lock the start caret rect; this is what the candidate panel and highlight anchors to
        startCaretRect = caretRect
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
    }

    private func appendCharacters(_ chars: String) {
        guard isCapturing else { return }
        searchBuffer.append(chars)
        typedCount += chars.count
        selectedIndex = 0
        currentCandidates = SymbolRegistry.shared.search(query: searchBuffer)
        updatePanels()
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
        startCaretRect = nil
        capturingPID = 0
        CandidatePanel.shared.hide()
        InlineHighlightPanel.shared.hide()
    }

    private func updatePanels() {
        guard isCapturing, !currentCandidates.isEmpty else {
            CandidatePanel.shared.hide()
            InlineHighlightPanel.shared.hide()
            return
        }

        // Always use startCaretRect so the panel stays anchored to where typing began
        CandidatePanel.shared.update(
            candidates: currentCandidates,
            selectedIndex: selectedIndex,
            caretRect: startCaretRect,
            onSelect: { [weak self] index in
                self?.commitIndex(index)
            }
        )

        updateHighlight()
    }

    private func updateHighlight() {
        guard isCapturing, let start = startCaretRect else {
            InlineHighlightPanel.shared.hide()
            return
        }

        guard typedCount > 0 else {
            InlineHighlightPanel.shared.hide()
            return
        }

        // Use only character-count estimation — never expand based on caret-rect difference,
        // which is unreliable across apps and can span the entire text field.
        let estimatedCharWidth: CGFloat = 9.0
        let estimatedWidth = min(CGFloat(typedCount) * estimatedCharWidth, 300.0)

        let highlightRect = NSRect(
            x: start.origin.x - 1,
            y: start.origin.y - 1,
            width: estimatedWidth + 2,
            height: max(start.height, 14) + 2
        )

        InlineHighlightPanel.shared.update(rect: highlightRect)
    }
}
