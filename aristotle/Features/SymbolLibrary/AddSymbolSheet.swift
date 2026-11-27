//
//  AddSymbolSheet.swift
//  Aristotle
//

import SwiftUI

public struct AddSymbolSheet: View {
    @Environment(\.dismiss) private var dismiss
    private var store = SymbolStore.shared

    @State private var name: String = ""
    @State private var symbol: String = ""
    @State private var category: String = "Custom"

    public init() {}

    public var body: some View {
        VStack(spacing: 12) {
            Text("Add Custom Symbol")
                .font(.headline)

            Form {
                TextField("Shortcut Name (e.g. shrug, infty)", text: $name)
                TextField("Symbol / Text (e.g. ¯\\_(ツ)_/¯, ∜)", text: $symbol)
                TextField("Category (optional)", text: $category)
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save Symbol") {
                    store.addCustomSymbol(
                        name: name,
                        symbol: symbol,
                        category: category.isEmpty ? "Custom" : category
                    )
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(
                    name.trimmingCharacters(in: .whitespaces).isEmpty ||
                    symbol.trimmingCharacters(in: .whitespaces).isEmpty
                )
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 16)
        .frame(width: 400, height: 260)
    }
}
