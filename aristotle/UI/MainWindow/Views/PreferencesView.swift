//
//  PreferencesView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public struct PreferencesView: View {
    @AppStorage("Aristotle_CommitOnSpace") private var commitOnSpace = false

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
}
