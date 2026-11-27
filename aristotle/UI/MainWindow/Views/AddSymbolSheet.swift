//
//  AddSymbolSheet.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public struct AddSymbolSheet: View {
    @ObservedObject var registry = SymbolRegistry.shared
    @Binding var isPresented: Bool

    @State private var name: String = ""
    @State private var symbol: String = ""
    @State private var category: String = "Custom"

    public init(isPresented: Binding<Bool>) {
        self._isPresented = isPresented
    }

    public var body: some View {
        VStack(spacing: 16) {
            Text("Add Custom Symbol")
                .font(.headline)

            Form {
                TextField("Shortcut Name (e.g. shrug, infty)", text: $name)
                TextField("Symbol / Text (e.g. ¯\\_(ツ)_/¯, ∜)", text: $symbol)
                TextField("Category (optional)", text: $category)
            }
            .textFieldStyle(.roundedBorder)

            HStack {
                Button("Cancel") {
                    isPresented = false
                    reset()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Save Symbol") {
                    registry.addCustomSymbol(
                        name: name,
                        symbol: symbol,
                        category: category.isEmpty ? "Custom" : category
                    )
                    isPresented = false
                    reset()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || symbol.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 380)
    }

    private func reset() {
        name = ""
        symbol = ""
        category = "Custom"
    }
}
