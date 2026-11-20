# Building Aristotle: macOS Native Input Method (IME) Tutorial

This tutorial guides you through building **Aristotle**, a native macOS Input Method that allows users to type special characters and symbols faster across any app (MS Word, Google Docs, Safari, Notes, Terminal, etc.) using in-place marked-text highlighting and a floating candidate bar modeled after the macOS accent picker.

---

## Table of Contents
1. [Core Conceptual Architecture](#core-conceptual-architecture)
2. [Step 1: Configuring Xcode & Info.plist](#step-1-configuring-xcode--infoplist)
3. [Step 2: App Entry Point & IMKServer Initialization](#step-2-app-entry-point--imkserver-initialization)
4. [Step 3: Event Handling in AristotleInputController](#step-3-event-handling-in-aristotleinputcontroller)
5. [Step 4: In-Place Text Highlighting (Marked Text)](#step-4-in-place-text-highlighting-marked-text)
6. [Step 5: Caret Tracking & Screen Coordinates](#step-5-caret-tracking--screen-coordinates)
7. [Step 6: Building the Non-Activating Floating Candidate Window](#step-6-building-the-non-activating-floating-candidate-window)
8. [Step 7: Fuzzy Matching & Symbol Dictionary](#step-7-fuzzy-matching--symbol-dictionary)
9. [Step 8: Installing, Testing & Debugging](#step-8-installing-testing--debugging)

---

## Core Conceptual Architecture

macOS uses a three-way interaction between the keyboard, the active foreground application, and your input method:

```mermaid
sequenceDiagram
    participant User as Keyboard
    participant App as Active App (Word, Notes, Safari)
    participant IMK as Aristotle (IMKInputController)
    
    User->>App: Keystroke Event (NSEvent)
    App->>IMK: handle(event, client)
    alt In Normal Mode
        IMK-->>App: return false (Pass key through to app)
    else In Symbol Mode (Active Composition)
        IMK->>App: client.setMarkedText(attributedQuery, ...)
        IMK->>IMK: Show floating candidate bar above caret
        IMK-->>App: return true (Consume key event)
    end
    User->>IMK: Hits '1' or 'Enter'
    IMK->>App: client.insertText("α", replacementRange)
    IMK->>IMK: Hide candidate bar
    IMK-->>App: return true
```

### The Three Pillars of `InputMethodKit`:
1. **`IMKServer`**: Registers your app with macOS Text Input Services via Mach IPC.
2. **`IMKInputController`**: Intercepts keyboard events and manages typing state.
3. **`NSTextInputClient`**: The protocol implemented by the host app (Safari, Pages, Word) allowing you to set marked text, read the cursor screen coordinates, and insert the final symbol.

---

## Step 1: Configuring Xcode & Info.plist

### 1. What You Need to Know
An Input Method is an ordinary macOS app bundle, but macOS only registers it as an input source if its `Info.plist` contains the exact keys defined by Text Input Services (TIS). If one key is misspelled or missing, macOS will silently ignore your app.

### 2. Key Configurations

| Key | Type | Value | Why It Matters |
| :--- | :--- | :--- | :--- |
| `InputMethodConnectionName` | String | `$(PRODUCT_BUNDLE_IDENTIFIER)_Connection` | Mach port name used by macOS IPC to route keystrokes from other apps to Aristotle. |
| `InputMethodServerControllerClass` | String | `AristotleInputController` | The name of your custom `IMKInputController` class. |
| `InputMethodServerDelegateClass` | String | `AristotleInputController` | The delegate class receiving lifecycle callbacks. |
| `LSUIElement` | Boolean | `YES` | Tells macOS this is a background agent—it won't show in the Dock or Command-Tab switcher. |
| `tsInputMethodCharacterRepertoireKey` | Array of Strings | `["Latn"]` | Declares Latin script support so macOS pairs it with standard QWERTY/Latin keyboards. |
| `ComponentInputModeDict` | Dictionary | *(Input mode definition)* | Maps input modes (e.g. `com.apple.inputmethod.Roman`). |

### 3. Resources to Learn This Step
* 📖 **Apple Official Guide:** [Apple Archive: Setting Up Info.plist for an Input Method](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/InputMethodKitProdGuide/CreatinganInputMethod/CreatinganInputMethod.html) — Read this section carefully; it details the exact plist dictionary keys.
* 💻 **Real-World Reference Code:** [Rime Squirrel's Info.plist](https://github.com/rime/squirrel/blob/master/Squirrel-Info.plist) — Inspect lines 15–50 to see an industry-standard production `Info.plist` for a macOS input method.
* 📺 **Video Tutorial:** [Xcode: Understanding Info.plist and Build Settings (YouTube)](https://www.youtube.com/results?search_query=xcode+info+plist+custom+keys+macos) — Helpful if you haven't added custom plist dictionaries or raw keys in modern Xcode versions.

---

## Step 2: App Entry Point & IMKServer Initialization

### 1. What You Need to Know
Default SwiftUI apps use `@main struct aristotleApp: App`. However, an Input Method needs to spin up an `IMKServer` instance when the application starts and keep it alive in memory. The cleanest way in modern Swift is using an `NSApplicationDelegate` via `@NSApplicationDelegateAdaptor`.

### 2. Code Pattern

```swift
import Cocoa
import InputMethodKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var server: IMKServer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Read the connection name declared in Step 1's Info.plist
        guard let connectionName = Bundle.main.infoDictionary?["InputMethodConnectionName"] as? String,
              let bundleIdentifier = Bundle.main.bundleIdentifier else {
            fatalError("Missing InputMethodConnectionName or Bundle Identifier in Info.plist")
        }

        // Connect Aristotle to the macOS Input Method system
        server = IMKServer(name: connectionName, bundleIdentifier: bundleIdentifier)
        NSLog("Aristotle IMKServer successfully launched.")
    }
}
```

In your main app struct:
```swift
import SwiftUI

@main
struct aristotleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Settings / Preferences window (can be opened from MenuBar)
        Settings {
            SettingsView()
        }
    }
}
```

### 3. Resources to Learn This Step
* 📖 **Apple Documentation:** [Apple Developer: IMKServer Class Reference](https://developer.apple.com/documentation/inputmethodkit/imkserver) — Explains the server initialization lifecycle and parameters.
* 📖 **Bridging SwiftUI & AppKit:** [Hacking with Swift: How to add an AppDelegate to a SwiftUI app](https://www.hackingwithswift.com/quick-start/swiftui/how-to-add-an-appdelegate-to-a-swiftui-app) — Shows how `@NSApplicationDelegateAdaptor` bridges AppKit app lifecycles with SwiftUI.
* 💻 **Real-World Reference:** [OpenVanilla Server Setup](https://github.com/openvanilla/openvanilla-mac/blob/master/OpenVanilla/AppDelegate.swift) — See how an open-source IME manages its server lifecycle.

---

## Step 3: Event Handling in AristotleInputController

### 1. What You Need to Know
`IMKInputController` is the heart of your app. Every single keystroke in the focused application is forwarded to your controller's `handle(_:client:) -> Bool` method:
* Returning `false` tells macOS: *"I don't need this key—forward it to the foreground app as normal."*
* Returning `true` tells macOS: *"I intercepted and consumed this key—do not send it to the foreground app."*

Because the Objective-C runtime instantiates this class dynamically based on your `Info.plist`, you **must** decorate your class with `@objc(AristotleInputController)`.

### 2. Code Pattern

```swift
import Cocoa
import InputMethodKit

@objc(AristotleInputController)
class AristotleInputController: IMKInputController {
    
    private var isComposing = false
    private var searchBuffer = ""
    
    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let client = sender as? NSTextInputClient, event.type == .keyDown else {
            return false
        }
        
        let keyCode = event.keyCode
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        
        // 1. Detect Activation Shortcut (e.g. Option + Space: keyCode 49)
        if modifiers == .option && keyCode == 49 {
            startComposition(client: client)
            return true
        }
        
        // 2. If actively capturing a symbol query
        if isComposing {
            return processCompositionKey(event: event, client: client)
        }
        
        // 3. Normal typing (pass-through with zero latency)
        return false
    }

    private func startComposition(client: NSTextInputClient) {
        isComposing = true
        searchBuffer = ""
        updateMarkedText(client: client)
    }

    private func processCompositionKey(event: NSEvent, client: NSTextInputClient) -> Bool {
        let keyCode = event.keyCode

        // Escape: Cancel composition
        if keyCode == 53 {
            cancelComposition(client: client)
            return true
        }

        // Backspace: Remove last character
        if keyCode == 51 {
            if !searchBuffer.isEmpty {
                searchBuffer.removeLast()
                updateMarkedText(client: client)
                if searchBuffer.isEmpty {
                    cancelComposition(client: client)
                }
            } else {
                cancelComposition(client: client)
            }
            return true
        }

        // Number keys 1-9: Commit selected candidate
        if let chars = event.characters, let num = Int(chars), (1...9).contains(num) {
            commitCandidate(at: num - 1, client: client)
            return true
        }

        // Return / Enter (keyCode 36) or Space (keyCode 49): Commit top match
        if keyCode == 36 || keyCode == 49 {
            commitTopCandidate(client: client)
            return true
        }

        // Standard letters typed into buffer
        if let chars = event.characters, chars.allSatisfy({ $0.isLetter }) {
            searchBuffer.append(chars)
            updateMarkedText(client: client)
            return true
        }

        return false
    }
}
```

### 3. Resources to Learn This Step
* 📖 **Apple Documentation:** [Apple Developer: IMKInputController Class Reference](https://developer.apple.com/documentation/inputmethodkit/imkinputcontroller)
* 📖 **macOS Virtual Key Codes:** [Eastman Reference: Complete macOS Virtual Key Codes](https://eastmanreference.com/complete-list-of-mac-virtual-key-codes) — Reference table for key codes (e.g., Space = 49, Escape = 53, Delete = 51).
* 📖 **NSEvent Modifier Flags:** [Apple Developer: NSEvent.ModifierFlags](https://developer.apple.com/documentation/appkit/nsevent/modifierflags) — How to detect Option, Command, Shift, and Control.
* 📺 **Video Tutorial:** [Handling Keyboard Events on macOS in Swift (YouTube)](https://www.youtube.com/results?search_query=NSEvent+keyDown+swift+macos)

---

## Step 4: In-Place Text Highlighting (Marked Text)

### 1. What You Need to Know
This is how Aristotle achieves **highlighted text in-place** inside Word, Google Docs, Safari, and Notes.

Instead of writing raw text, you pass an `NSAttributedString` to `client.setMarkedText(...)`. The host app applies your custom background color and text color directly inside its active line.

### 2. Code Pattern

```swift
private func updateMarkedText(client: NSTextInputClient) {
    // Custom visual style for uncommitted text
    let styling: [NSAttributedString.Key: Any] = [
        .backgroundColor: NSColor.systemIndigo.withAlphaComponent(0.25),
        .foregroundColor: NSColor.systemIndigo,
        .underlineStyle: NSUnderlineStyle.single.rawValue
    ]
    
    let attributedString = NSAttributedString(string: searchBuffer, attributes: styling)
    
    // Injects the styled composition string into the target app
    client.setMarkedText(
        attributedString,
        selectionRange: NSRange(location: searchBuffer.count, length: 0),
        replacementRange: NSRange(location: NSNotFound, length: NSNotFound)
    )
}

private func cancelComposition(client: NSTextInputClient) {
    isComposing = false
    searchBuffer = ""
    // Passing an empty string clears marked text from the document
    client.setMarkedText(
        "",
        selectionRange: NSRange(location: 0, length: 0),
        replacementRange: NSRange(location: NSNotFound, length: NSNotFound)
    )
}
```

### 3. Resources to Learn This Step
* 📖 **Apple Documentation:** [NSTextInputClient Protocol](https://developer.apple.com/documentation/appkit/nstextinputclient) — Read the sections on `setMarkedText` and marked text ranges.
* 📖 **Apple Documentation:** [NSAttributedString Styling](https://developer.apple.com/documentation/foundation/nsattributedstring) — Standard keys for text formatting, foreground, background, and underlines.
* 💻 **Reference Implementation:** [Squirrel's Marked Text Handling](https://github.com/rime/squirrel/blob/master/SquirrelInputController.m) — Search for `setMarkedText` in Squirrel to see how a production app clears and updates marked text.

---

## Step 5: Caret Tracking & Screen Coordinates

### 1. What You Need to Know
To position your candidate panel right above the cursor (like the native accent picker), you ask the client for the screen bounding box of the active text range using `firstRect(forCharacterRange:actualRange:)`.

*Crucial Gotcha:* macOS screen coordinates have `(0, 0)` at the **bottom-left** of the primary screen, whereas window frames and iOS/Web coordinates often start from the top-left.

### 2. Code Pattern

```swift
private func getCaretScreenRect(client: NSTextInputClient) -> NSRect {
    var actualRange = NSRange()
    // Query position of the marked text
    let rect = client.firstRect(
        forCharacterRange: NSRange(location: 0, length: searchBuffer.count),
        actualRange: &actualRange
    )
    return rect
}
```

### 3. Resources to Learn This Step
* 📖 **Apple Documentation:** [firstRect(forCharacterRange:actualRange:)](https://developer.apple.com/documentation/appkit/nstextinputclient/1438258-firstrect)
* 📖 **Understanding macOS Screen Coordinates:** [NSScreen Coordinate System Guide](https://developer.apple.com/documentation/appkit/nsscreen) — Explains flipped screen coordinates and multi-monitor setups.
* 💬 **Deep-Dive Community Discussion:** [StackOverflow: Converting firstRect coordinates to NSWindow coordinates](https://stackoverflow.com/questions/tagged/nstextinputclient) — Practical solutions for coordinate transformation quirks between apps.

---

## Step 6: Building the Non-Activating Floating Candidate Window

### 1. What You Need to Know
A regular `NSWindow` cannot be used here because clicking or showing it will **steal focus** from the target application (Word, Safari), causing the text field to deactivate.

You must use an **`NSPanel`** configured with:
* `styleMask: [.nonactivatingPanel, .borderless]`
* `level: .popUpMenu` or `.floating` (stays on top)
* `isOpaque = false`, `backgroundColor = .clear`
* An `NSVisualEffectView` with `.hudWindow` material to reproduce the translucent, rounded blur from your screenshot.

### 2. Code Pattern

```swift
import Cocoa
import SwiftUI

class CandidatePanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 60),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        self.level = .popUpMenu
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
    }

    func show(above screenRect: NSRect, candidates: [SymbolItem]) {
        let hostingView = NSHostingView(rootView: CandidateBarView(candidates: candidates))
        self.contentView = hostingView
        
        // Position directly above the caret
        let xPos = screenRect.origin.x
        let yPos = screenRect.origin.y + screenRect.height + 6
        self.setFrameTopLeftPoint(NSPoint(x: xPos, y: yPos))
        
        self.orderFront(nil)
    }
}
```

SwiftUI Candidate Bar View (matches the macOS accent picker aesthetic):
```swift
struct CandidateBarView: View {
    let candidates: [SymbolItem]

    var body: some View {
        HStack(spacing: 16) {
            ForEach(Array(candidates.prefix(9).enumerated()), id: \.offset) { index, item in
                VStack(spacing: 4) {
                    Text(item.symbol)
                        .font(.system(size: 20, weight: .medium))
                    Text("\(index + 1)")
                        .font(.system(size: 10, weight: .regular))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
    }
}
```

### 3. Resources to Learn This Step
* 📖 **Apple Documentation:** [NSPanel Class](https://developer.apple.com/documentation/appkit/nspanel) and [NSWindow.Level](https://developer.apple.com/documentation/appkit/nswindow/level)
* 📖 **Vibrant Blur Effects:** [NSVisualEffectView Guide](https://developer.apple.com/documentation/appkit/nsvisualeffectview) — Learn about materials like `.hudWindow` and `.popover`.
* 📺 **Video Tutorial:** [Creating Spotlight-style Floating Panels in macOS with SwiftUI and AppKit (YouTube)](https://www.youtube.com/results?search_query=macos+floating+panel+swiftui+nspanel)

---

## Step 7: Fuzzy Matching & Symbol Dictionary

### 1. What You Need to Know
As the user types letters (`a` → `al` → `alp`), Aristotle needs to filter a database of symbols and return ranked matches with their key shortcut (1–9).

### 2. Code Pattern

```swift
struct SymbolItem: Identifiable {
    let id = UUID()
    let name: String      // e.g. "alpha"
    let symbol: String    // e.g. "α"
    let category: String  // e.g. "Greek"
}

class SymbolRegistry {
    static let shared = SymbolRegistry()
    
    let symbols: [SymbolItem] = [
        // Greek
        SymbolItem(name: "alpha", symbol: "α", category: "Greek"),
        SymbolItem(name: "beta", symbol: "β", category: "Greek"),
        SymbolItem(name: "gamma", symbol: "γ", category: "Greek"),
        SymbolItem(name: "delta", symbol: "δ", category: "Greek"),
        SymbolItem(name: "lambda", symbol: "λ", category: "Greek"),
        SymbolItem(name: "omega", symbol: "ω", category: "Greek"),
        SymbolItem(name: "Delta", symbol: "Δ", category: "Greek"),
        SymbolItem(name: "Omega", symbol: "Ω", category: "Greek"),
        
        // Math & Calculus
        SymbolItem(name: "sum", symbol: "∑", category: "Math"),
        SymbolItem(name: "integral", symbol: "∫", category: "Math"),
        SymbolItem(name: "sqrt", symbol: "√", category: "Math"),
        SymbolItem(name: "infinity", symbol: "∞", category: "Math"),
        SymbolItem(name: "partial", symbol: "∂", category: "Math"),
        SymbolItem(name: "approx", symbol: "≈", category: "Math"),
        SymbolItem(name: "neq", symbol: "≠", category: "Math"),
        
        // Logic & Sets
        SymbolItem(name: "in", symbol: "∈", category: "Logic"),
        SymbolItem(name: "forall", symbol: "∀", category: "Logic"),
        SymbolItem(name: "exists", symbol: "∃", category: "Logic"),
        SymbolItem(name: "subset", symbol: "⊂", category: "Logic"),
        SymbolItem(name: "emptyset", symbol: "∅", category: "Logic"),
        
        // Arrows
        SymbolItem(name: "rightarrow", symbol: "→", category: "Arrows"),
        SymbolItem(name: "leftarrow", symbol: "←", category: "Arrows"),
        SymbolItem(name: "implies", symbol: "⇒", category: "Arrows")
    ]
    
    func search(query: String) -> [SymbolItem] {
        guard !query.isEmpty else { return [] }
        return symbols.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }
}
```

### 3. Resources to Learn This Step
* 📖 **Algorithms in Swift:** [Swift Algorithm Club: Fuzzy Search & String Matching](https://github.com/kodecocodes/swift-algorithm-club)
* 📖 **Unicode Character Database:** [Unicode Technical Report #25: Unicode Support for Mathematics](https://www.unicode.org/reports/tr25/) — A comprehensive resource of mathematical symbols and their standard names.

---

## Step 8: Installing, Testing & Debugging

### 1. What You Need to Know
Input Methods cannot be debugged with Xcode's standard "Run" button the same way normal apps are. They must reside in `~/Library/Input Methods/` and be launched by macOS Text Input Services.

### 2. Deployment Commands
Add a **Post-Action Build Script** or run this in your terminal after building:
```bash
# 1. Copy the compiled app to the user's Input Methods directory
cp -R "$BUILT_PRODUCTS_DIR/aristotle.app" ~/Library/Input\ Methods/

# 2. Kill any running cached instances so macOS reloads the new binary
killall aristotle 2>/dev/null || true
```

### 3. Registering in System Settings
1. Open **System Settings → Keyboard → Text Input → Edit...**
2. Click the `+` icon at the bottom-left of the input sources list.
3. Look under **English** or **Others** for **Aristotle** and add it.

### 4. How to Debug via Console.app
Because Xcode's LLDB debugger will not remain attached when external apps invoke your input method, use Apple's unified logging system:

```swift
import OSLog

let logger = Logger(subsystem: "com.aristotle.inputmethod", category: "InputController")
logger.info("Captured key event: \(event.keyCode)")
```

Open **Console.app**, filter by Subsystem `com.aristotle.inputmethod`, and inspect your live logs in real time.

### 5. Resources to Learn This Step
* 📖 **Apple Documentation:** [Apple Unified Logging (OSLog)](https://developer.apple.com/documentation/os/logging)
* 📺 **Video Tutorial:** [Mastering Console.app and Unified Logging in Swift (YouTube)](https://www.youtube.com/results?search_query=oslog+console+app+macos+swift)
