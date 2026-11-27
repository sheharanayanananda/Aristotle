//
//  SymbolLibraryView.swift
//  Aristotle
//

import SwiftUI

public struct SymbolLibraryView: View {
    private var store = SymbolStore.shared
    @State private var searchText = ""
    @State private var selectedCategory = "All"
    @State private var showingAddSheet = false

    public init() {}

    private var categories: [String] {
        let unique = Set(store.allSymbols.map(\.category)).sorted()
        return ["All"] + unique
    }

    private var filteredSymbols: [SymbolItem] {
        store.allSymbols.filter { item in
            let matchesCategory = (selectedCategory == "All") || (item.category == selectedCategory)
            let matchesSearch = searchText.isEmpty ||
                item.name.localizedCaseInsensitiveContains(searchText) ||
                item.symbol.contains(searchText) ||
                item.category.localizedCaseInsensitiveContains(searchText)
            return matchesCategory && matchesSearch
        }
    }

    public var body: some View {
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
                    Button(role: .destructive) {
                        store.deleteCustomSymbol(id: item.id)
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("Built-in")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .width(64)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(16)
        .searchable(text: $searchText, placement: .toolbar, prompt: "Search symbols...")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Picker("Category", selection: $selectedCategory) {
                    ForEach(categories, id: \.self) { category in
                        Text(category).tag(category)
                    }
                }
                .labelsHidden()
                .frame(width: 140)
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("Add Symbol", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddSymbolSheet()
        }
    }
}
