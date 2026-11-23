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
    private var currentCandidates: [SymbolItem] = []
    private var selectedIndex = 0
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

        // 1. Detect Trigger Shortcut (Option + Space: keyCode 49)
        let hasOption = flags.contains(.maskAlternate)
        let hasCommand = flags.contains(.maskCommand)
        let hasControl = flags.contains(.maskControl)

        if !isCapturing && hasOption && !hasCommand && !hasControl && keyCode == 49 {
            DispatchQueue.main.async {
                self.startCapture()
            }
            return nil // Swallow Option+Space
        }

        // 2. Process keystrokes while capturing
        if isCapturing {
            // Escape: Cancel immediately
            if keyCode == 53 {
                DispatchQueue.main.async {
                    self.cancel()
                }
                return nil
            }

            // Backspace (keyCode 51)
            if keyCode == 51 {
                DispatchQueue.main.async {
                    self.handleBackspace()
                }
                return nil
            }

            // Return / Enter (keyCode 36)
            if keyCode == 36 {
                DispatchQueue.main.async {
                    self.commitTopOrSelected()
                }
                return nil
            }

            // Space (keyCode 49)
            if keyCode == 49 {
                let commitOnSpace = UserDefaults.standard.bool(forKey: "Aristotle_CommitOnSpace")
                if commitOnSpace || !searchBuffer.isEmpty {
                    DispatchQueue.main.async {
                        self.commitTopOrSelected()
                    }
                    return nil
                }
            }

            // Tab (keyCode 48) or Right Arrow (124)
            if keyCode == 48 || keyCode == 124 {
                DispatchQueue.main.async {
                    self.cycleSelection(forward: true)
                }
                return nil
            }

            // Left Arrow (123)
            if keyCode == 123 {
                DispatchQueue.main.async {
                    self.cycleSelection(forward: false)
                }
                return nil
            }

            // Number keys 1-9
            if let nsEvent = NSEvent(cgEvent: event),
               let chars = nsEvent.characters,
               let number = Int(chars),
               (1...9).contains(number) {
                DispatchQueue.main.async {
                    self.commitIndex(number - 1)
                }
                return nil
            }

            // Character input
            if let nsEvent = NSEvent(cgEvent: event),
               let chars = nsEvent.characters,
               !chars.isEmpty {
                let printable = chars.filter { !$0.isNewline && !$0.isWhitespace }
                if !printable.isEmpty {
                    DispatchQueue.main.async {
                        self.appendCharacters(printable)
                    }
                    return nil
                }
            }

            return nil // Swallow any other keys while in search mode
        }

        return Unmanaged.passRetained(event)
    }

    // MARK: - State Management

    private func startCapture() {
        isCapturing = true
        searchBuffer = ""
        selectedIndex = 0
        activeCaretRect = AXCaretTracker.getCurrentCaretRect()
        currentCandidates = SymbolRegistry.shared.allSymbols
        CandidatePanel.shared.update(
            query: searchBuffer,
            candidates: currentCandidates,
            selectedIndex: selectedIndex,
            caretRect: activeCaretRect
        )
    }

    private func handleBackspace() {
        if !searchBuffer.isEmpty {
            searchBuffer.removeLast()
            if searchBuffer.isEmpty {
                currentCandidates = SymbolRegistry.shared.allSymbols
            } else {
                currentCandidates = SymbolRegistry.shared.search(query: searchBuffer)
            }
            selectedIndex = 0
            CandidatePanel.shared.update(
                query: searchBuffer,
                candidates: currentCandidates,
                selectedIndex: selectedIndex,
                caretRect: activeCaretRect
            )
        } else {
            cancel()
        }
    }

    private func appendCharacters(_ chars: String) {
        searchBuffer.append(chars)
        selectedIndex = 0
        currentCandidates = SymbolRegistry.shared.search(query: searchBuffer)
        CandidatePanel.shared.update(
            query: searchBuffer,
            candidates: currentCandidates,
            selectedIndex: selectedIndex,
            caretRect: activeCaretRect
        )
    }

    private func cycleSelection(forward: Bool) {
        guard !currentCandidates.isEmpty else { return }
        let count = min(9, currentCandidates.count)
        if forward {
            selectedIndex = (selectedIndex + 1) % count
        } else {
            selectedIndex = (selectedIndex - 1 + count) % count
        }
        CandidatePanel.shared.update(
            query: searchBuffer,
            candidates: currentCandidates,
            selectedIndex: selectedIndex,
            caretRect: activeCaretRect
        )
    }

    private func commitTopOrSelected() {
        guard !currentCandidates.isEmpty, selectedIndex < currentCandidates.count else {
            cancel()
            return
        }
        commitIndex(selectedIndex)
    }

    private func commitIndex(_ index: Int) {
        guard index < currentCandidates.count else { return }
        let symbol = currentCandidates[index].symbol
        
        // Hide panel first
        isCapturing = false
        searchBuffer = ""
        currentCandidates = []
        selectedIndex = 0
        CandidatePanel.shared.hide()

        // Insert symbol into focused app
        TextInsertionEngine.insert(symbol: symbol)
    }

    public func cancel() {
        isCapturing = false
        searchBuffer = ""
        currentCandidates = []
        selectedIndex = 0
        CandidatePanel.shared.hide()
    }
}
