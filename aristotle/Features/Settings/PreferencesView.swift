//
//  PreferencesView.swift
//  Aristotle
//

import SwiftUI

public struct PreferencesView: View {
    public init() {}

    public var body: some View {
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
                Text("Press Option + Space anywhere to open or dismiss the floating symbol palette.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(header: Text("Palette Position").font(.headline)) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Drag anywhere to reposition")
                        Text("Aristotle remembers where you place the palette.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Reset Position") {
                        SymbolPalettePanel.shared.resetPosition()
                    }
                    .buttonStyle(.bordered)
                }
            }

            Section(header: Text("Quick Guide").font(.headline)) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("1. Press Option + Space anywhere to open the palette.")
                    Text("2. Type a symbol name (e.g. 'alpha' or 'sum') — nothing leaks into your document.")
                    Text("3. Use ↑ / ↓ arrows or scroll to browse; press Space or Enter to insert without touching your clipboard.")
                    Text("4. Click the Copy button on any row to copy a symbol directly.")
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Color.clear.frame(width: 1, height: 28)
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }
}
