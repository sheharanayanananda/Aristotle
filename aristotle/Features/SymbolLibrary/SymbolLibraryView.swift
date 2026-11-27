//
//  SymbolLibraryView.swift
//  Aristotle
//

import AppKit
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
        store.filter(query: searchText, category: selectedCategory, limit: 200)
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
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .padding(.top, 4)
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                NativeSearchField(text: $searchText, placeholder: "Search")
                    .frame(width: 140)

                Menu {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    Label(
                        selectedCategory == "All" ? "Filter" : selectedCategory,
                        systemImage: selectedCategory == "All"
                            ? "line.3.horizontal.decrease.circle"
                            : "line.3.horizontal.decrease.circle.fill"
                    )
                }
                .help("Filter by category")
            }

            ToolbarSpacer(.flexible)

            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderedProminent)
                .help("Add Symbol")
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddSymbolSheet()
        }
    }
}

private struct NativeSearchField: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.placeholderString = placeholder
        field.controlSize = .regular
        field.delegate = context.coordinator
        field.sendsSearchStringImmediately = true
        return field
    }

    func updateNSView(_ nsView: NSSearchField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        if nsView.placeholderString != placeholder {
            nsView.placeholderString = placeholder
        }
    }

    final class Coordinator: NSObject, NSSearchFieldDelegate {
        @Binding var text: String

        init(text: Binding<String>) {
            _text = text
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSSearchField else { return }
            text = field.stringValue
        }
    }
}
