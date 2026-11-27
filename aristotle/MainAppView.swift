//
//  MainAppView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI
import ApplicationServices

public enum NavigationSection: String, CaseIterable, Identifiable {
    case characters = "Characters"
    case preferences = "Preferences"
    case account = "Account"
    case status = "Status & About"

    public var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .characters: return "character.book.closed"
        case .preferences: return "gearshape.fill"
        case .account: return "person.crop.circle.fill"
        case .status: return "info.circle.fill"
        }
    }

    var badgeColor: Color {
        switch self {
        case .characters: return Color.blue
        case .preferences: return Color(NSColor.systemGray)
        case .account: return Color(red: 0.38, green: 0.35, blue: 0.85)
        case .status: return Color.orange
        }
    }
}

public struct MainAppView: View {
    @ObservedObject var registry = SymbolRegistry.shared
    @AppStorage("Aristotle_CommitOnSpace") private var commitOnSpace = false

    @State private var selectedSection: NavigationSection? = .characters
    @State private var searchText = ""
    @State private var selectedCategory = "All"
    @State private var showingAddSheet = false
    @State private var newName = ""
    @State private var newSymbol = ""
    @State private var newCategory = "Custom"
    @State private var isAccessibilityGranted = AXIsProcessTrusted()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(NavigationSection.allCases, selection: $selectedSection) { section in
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(section.badgeColor)
                            .frame(width: 24, height: 24)

                        Image(systemName: section.systemImage)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                    }

                    Text(section.rawValue)
                        .font(.system(size: 13, weight: .regular))

                    Spacer()
                }
                .padding(.vertical, 3)
                .tag(section)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
            .listStyle(.sidebar)
        } detail: {
            Group {
                switch selectedSection ?? .characters {
                case .characters:
                    charactersView
                case .preferences:
                    preferencesView
                case .account:
                    accountView
                case .status:
                    statusAndAboutView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 700, minHeight: 460)
        .sheet(isPresented: $showingAddSheet) {
            addSymbolSheet
        }
        .onAppear {
            isAccessibilityGranted = AXIsProcessTrusted()
        }
    }

    // MARK: - Characters Tab

    private var categories: [String] {
        let unique = Set(registry.allSymbols.map(\.category)).sorted()
        return ["All"] + unique
    }

    private var filteredSymbols: [SymbolItem] {
        registry.allSymbols.filter { item in
            let matchesCategory = (selectedCategory == "All") || (item.category == selectedCategory)
            let matchesSearch = searchText.isEmpty ||
                item.name.localizedCaseInsensitiveContains(searchText) ||
                item.symbol.contains(searchText) ||
                item.category.localizedCaseInsensitiveContains(searchText)
            return matchesCategory && matchesSearch
        }
    }

    private var charactersView: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search symbol name (e.g. alpha, sum, arrow)...", text: $searchText)
                        .textFieldStyle(.plain)
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(7)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.2), lineWidth: 1))

                Picker("Category", selection: $selectedCategory) {
                    ForEach(categories, id: \.self) { category in
                        Text(category).tag(category)
                    }
                }
                .labelsHidden()
                .frame(width: 140)

                Button(action: { showingAddSheet = true }) {
                    Label("Add Symbol", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }

            Table(filteredSymbols) {
                TableColumn("Symbol") { item in
                    Text(item.symbol)
                        .font(.system(size: 20, design: .serif))
                }
                .width(min: 60, ideal: 70, max: 80)

                TableColumn("Trigger Name") { item in
                    Text(item.name)
                        .font(.system(.body, design: .monospaced))
                }
                .width(min: 140, ideal: 180)

                TableColumn("Category") { item in
                    Text(item.category)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.secondary.opacity(0.15)))
                }
                .width(min: 110, ideal: 130)

                TableColumn("Actions") { item in
                    if item.isCustom {
                        Button(role: .destructive, action: {
                            registry.deleteCustomSymbol(id: item.id)
                        }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("Built-in")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .width(64)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding(20)
    }

    // MARK: - Preferences Tab

    private var preferencesView: some View {
        Form {
            Section(header: Text("Activation Shortcut").font(.headline)) {
                HStack {
                    Text("Trigger Combination")
                    Spacer()
                    Text("⌥ Option + Space")
                        .font(.system(.body, design: .monospaced))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.15)))
                }
                Text("Press Option + Space anywhere (Word, Google Docs, Safari, Notes) to open the symbol picker.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section(header: Text("Commit Behavior").font(.headline)) {
                Toggle("Commit top candidate on Space", isOn: $commitOnSpace)
                Text("When enabled, pressing Space while the candidate bar is active inserts the top symbol (candidate 1). Enter and keys 1–9 always commit.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section(header: Text("Quick Guide").font(.headline)) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("1. In any app, press Option + Space.")
                    Text("2. Type a symbol name (e.g. 'alpha' or 'sum').")
                    Text("3. Press 1–9 or Enter to insert the symbol.")
                    Text("4. Press Escape to cancel.")
                }
                .font(.callout)
                .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Account Tab (Future Auth Foundation)

    private var accountView: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "person.crop.circle.badge.checkmark")
                .resizable()
                .scaledToFit()
                .frame(width: 56, height: 56)
                .foregroundColor(.accentColor)

            VStack(spacing: 6) {
                Text("Aristotle Account")
                    .font(.title2.bold())

                Text("Sign in to sync your custom symbol dictionaries, preferences, and usage stats across your Macs.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: 380)
            }

            VStack(spacing: 10) {
                Button(action: {}) {
                    Text("Sign In / Create Account")
                        .frame(width: 220)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(true)

                Text("Cloud Sync & Authentication coming soon")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 4)

            Spacer()
        }
        .padding(24)
    }

    // MARK: - Status & About Tab

    private var statusAndAboutView: some View {
        VStack(spacing: 16) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)

            VStack(spacing: 6) {
                Text("ARISTOTLE")
                    .font(.custom("Lora", size: 32))
                    .fontWeight(.medium)
                    .tracking(4)

                Text("Write Beyond the Ordinary")
                    .font(.custom("Times New Roman", size: 16).italic())
                    .foregroundColor(.secondary)
            }

            Divider()
                .frame(maxWidth: 460)
                .padding(.vertical, 8)

            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isAccessibilityGranted ? Color.green : Color.orange)
                        .frame(width: 28, height: 28)
                    Image(systemName: isAccessibilityGranted ? "checkmark" : "exclamationmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Accessibility Permission")
                        .font(.headline)
                    Text(isAccessibilityGranted ? "Granted — Ready to type anywhere" : "Permission required to detect Option + Space")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if !isAccessibilityGranted {
                    Button("Grant Permission") {
                        openAccessibilitySettings()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Refresh") {
                        isAccessibilityGranted = AXIsProcessTrusted()
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: 460)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(NSColor.controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.secondary.opacity(0.12), lineWidth: 0.5)
                    )
            )

            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(NSColor.systemGray))
                        .frame(width: 28, height: 28)
                    Image(systemName: "keyboard")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("macOS Keyboard Settings")
                        .font(.headline)
                    Text("Manage input sources, text replacements, and shortcuts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Open Keyboard Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.keyboard") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding(14)
            .frame(maxWidth: 460)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(NSColor.controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.secondary.opacity(0.12), lineWidth: 0.5)
                    )
            )

            Spacer()
        }
        .padding(24)
    }

    // MARK: - Add Symbol Sheet

    private var addSymbolSheet: some View {
        VStack(spacing: 16) {
            Text("Add Custom Symbol")
                .font(.headline)

            Form {
                TextField("Shortcut Name (e.g. shrug, infty)", text: $newName)
                TextField("Symbol / Text (e.g. ¯\\_(ツ)_/¯, ∜)", text: $newSymbol)
                TextField("Category (optional)", text: $newCategory)
            }
            .textFieldStyle(.roundedBorder)

            HStack {
                Button("Cancel") {
                    showingAddSheet = false
                    newName = ""
                    newSymbol = ""
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save Symbol") {
                    registry.addCustomSymbol(name: newName, symbol: newSymbol, category: newCategory.isEmpty ? "Custom" : newCategory)
                    showingAddSheet = false
                    newName = ""
                    newSymbol = ""
                }
                .keyboardShortcut(.defaultAction)
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty || newSymbol.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 380)
    }

    private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
