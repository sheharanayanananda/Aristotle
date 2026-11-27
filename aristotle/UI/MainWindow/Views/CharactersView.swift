//
//  CharactersView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public struct CharactersView: View {
    @ObservedObject var registry = SymbolRegistry.shared
    @State private var searchText = ""
    @State private var selectedCategory = "All"
    @State private var showingAddSheet = false

    public init() {}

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

    public var body: some View {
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
        .sheet(isPresented: $showingAddSheet) {
            AddSymbolSheet(isPresented: $showingAddSheet)
        }
    }
}
