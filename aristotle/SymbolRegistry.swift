//
//  SymbolRegistry.swift
//  aristotle
//
//  Created by Aristotle.
//

import Foundation
import Combine

public struct SymbolItem: Identifiable, Codable, Hashable {
    public var id: UUID
    public var name: String
    public var symbol: String
    public var category: String
    public var isCustom: Bool

    public init(id: UUID = UUID(), name: String, symbol: String, category: String = "General", isCustom: Bool = false) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.category = category
        self.isCustom = isCustom
    }
}

public final class SymbolRegistry: ObservableObject {
    public static let shared = SymbolRegistry()

    @Published public private(set) var customSymbols: [SymbolItem] = []
    
    private let customSymbolsKey = "Aristotle_CustomSymbols"
    private var allBuiltInSymbols: [SymbolItem] = []

    public init() {
        loadBuiltInSymbols()
        loadCustomSymbols()
    }

    public var allSymbols: [SymbolItem] {
        return customSymbols + allBuiltInSymbols
    }

    public func search(query: String, limit: Int = 9) -> [SymbolItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let lowerTrimmed = trimmed.lowercased()

        var exactCaseMatches: [SymbolItem] = []
        var exactCaseInsensitiveMatches: [SymbolItem] = []
        var prefixMatches: [SymbolItem] = []
        var containsMatches: [SymbolItem] = []
        var fuzzyMatches: [SymbolItem] = []

        var seenSymbols = Set<String>()

        func appendIfNew(_ item: SymbolItem, to list: inout [SymbolItem]) {
            if !seenSymbols.contains(item.symbol) {
                seenSymbols.insert(item.symbol)
                list.append(item)
            }
        }

        for item in allSymbols {
            let itemName = item.name
            let lowerItemName = itemName.lowercased()

            if itemName == trimmed {
                appendIfNew(item, to: &exactCaseMatches)
            } else if lowerItemName == lowerTrimmed {
                appendIfNew(item, to: &exactCaseInsensitiveMatches)
            } else if lowerItemName.hasPrefix(lowerTrimmed) {
                appendIfNew(item, to: &prefixMatches)
            } else if lowerItemName.contains(lowerTrimmed) {
                appendIfNew(item, to: &containsMatches)
            } else if isFuzzyMatch(needle: lowerTrimmed, haystack: lowerItemName) {
                appendIfNew(item, to: &fuzzyMatches)
            }
        }

        // Sort prefix and contains matches by shortest name first
        prefixMatches.sort { $0.name.count < $1.name.count }
        containsMatches.sort { $0.name.count < $1.name.count }

        let combined = exactCaseMatches + exactCaseInsensitiveMatches + prefixMatches + containsMatches + fuzzyMatches
        return Array(combined.prefix(limit))
    }

    public func addCustomSymbol(name: String, symbol: String, category: String = "Custom") {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, !cleanSymbol.isEmpty else { return }

        // Remove existing item with same name if any
        customSymbols.removeAll { $0.name.lowercased() == cleanName.lowercased() }
        let newItem = SymbolItem(name: cleanName, symbol: cleanSymbol, category: category, isCustom: true)
        customSymbols.insert(newItem, at: 0)
        saveCustomSymbols()
    }

    public func deleteCustomSymbol(id: UUID) {
        customSymbols.removeAll { $0.id == id }
        saveCustomSymbols()
    }

    private func isFuzzyMatch(needle: String, haystack: String) -> Bool {
        var needleIdx = needle.startIndex
        var haystackIdx = haystack.startIndex

        while needleIdx < needle.endIndex && haystackIdx < haystack.endIndex {
            if needle[needleIdx] == haystack[haystackIdx] {
                needleIdx = needle.index(after: needleIdx)
            }
            haystackIdx = haystack.index(after: haystackIdx)
        }
        return needleIdx == needle.endIndex
    }

    private func loadCustomSymbols() {
        if let data = UserDefaults.standard.data(forKey: customSymbolsKey),
           let decoded = try? JSONDecoder().decode([SymbolItem].self, from: data) {
            self.customSymbols = decoded
        }
    }

    private func saveCustomSymbols() {
        if let encoded = try? JSONEncoder().encode(customSymbols) {
            UserDefaults.standard.set(encoded, forKey: customSymbolsKey)
        }
    }

    private func loadBuiltInSymbols() {
        allBuiltInSymbols = [
            // Greek Lowercase
            SymbolItem(name: "alpha", symbol: "α", category: "Greek Lower"),
            SymbolItem(name: "beta", symbol: "β", category: "Greek Lower"),
            SymbolItem(name: "gamma", symbol: "γ", category: "Greek Lower"),
            SymbolItem(name: "delta", symbol: "δ", category: "Greek Lower"),
            SymbolItem(name: "epsilon", symbol: "ε", category: "Greek Lower"),
            SymbolItem(name: "zeta", symbol: "ζ", category: "Greek Lower"),
            SymbolItem(name: "eta", symbol: "η", category: "Greek Lower"),
            SymbolItem(name: "theta", symbol: "θ", category: "Greek Lower"),
            SymbolItem(name: "iota", symbol: "ι", category: "Greek Lower"),
            SymbolItem(name: "kappa", symbol: "κ", category: "Greek Lower"),
            SymbolItem(name: "lambda", symbol: "λ", category: "Greek Lower"),
            SymbolItem(name: "mu", symbol: "μ", category: "Greek Lower"),
            SymbolItem(name: "nu", symbol: "ν", category: "Greek Lower"),
            SymbolItem(name: "xi", symbol: "ξ", category: "Greek Lower"),
            SymbolItem(name: "pi", symbol: "π", category: "Greek Lower"),
            SymbolItem(name: "rho", symbol: "ρ", category: "Greek Lower"),
            SymbolItem(name: "sigma", symbol: "σ", category: "Greek Lower"),
            SymbolItem(name: "tau", symbol: "τ", category: "Greek Lower"),
            SymbolItem(name: "upsilon", symbol: "υ", category: "Greek Lower"),
            SymbolItem(name: "phi", symbol: "φ", category: "Greek Lower"),
            SymbolItem(name: "chi", symbol: "χ", category: "Greek Lower"),
            SymbolItem(name: "psi", symbol: "ψ", category: "Greek Lower"),
            SymbolItem(name: "omega", symbol: "ω", category: "Greek Lower"),

            // Greek Uppercase
            SymbolItem(name: "Alpha", symbol: "Α", category: "Greek Upper"),
            SymbolItem(name: "Beta", symbol: "Β", category: "Greek Upper"),
            SymbolItem(name: "Gamma", symbol: "Γ", category: "Greek Upper"),
            SymbolItem(name: "Delta", symbol: "Δ", category: "Greek Upper"),
            SymbolItem(name: "Theta", symbol: "Θ", category: "Greek Upper"),
            SymbolItem(name: "Lambda", symbol: "Λ", category: "Greek Upper"),
            SymbolItem(name: "Xi", symbol: "Ξ", category: "Greek Upper"),
            SymbolItem(name: "Pi", symbol: "Π", category: "Greek Upper"),
            SymbolItem(name: "Sigma", symbol: "Σ", category: "Greek Upper"),
            SymbolItem(name: "Phi", symbol: "Φ", category: "Greek Upper"),
            SymbolItem(name: "Psi", symbol: "Ψ", category: "Greek Upper"),
            SymbolItem(name: "Omega", symbol: "Ω", category: "Greek Upper"),

            // Calculus & Mathematics
            SymbolItem(name: "sum", symbol: "∑", category: "Math"),
            SymbolItem(name: "prod", symbol: "∏", category: "Math"),
            SymbolItem(name: "int", symbol: "∫", category: "Math"),
            SymbolItem(name: "iint", symbol: "∬", category: "Math"),
            SymbolItem(name: "iiint", symbol: "∭", category: "Math"),
            SymbolItem(name: "oint", symbol: "∮", category: "Math"),
            SymbolItem(name: "sqrt", symbol: "√", category: "Math"),
            SymbolItem(name: "infinity", symbol: "∞", category: "Math"),
            SymbolItem(name: "inf", symbol: "∞", category: "Math"),
            SymbolItem(name: "partial", symbol: "∂", category: "Math"),
            SymbolItem(name: "del", symbol: "∂", category: "Math"),
            SymbolItem(name: "nabla", symbol: "∇", category: "Math"),
            SymbolItem(name: "grad", symbol: "∇", category: "Math"),
            SymbolItem(name: "pm", symbol: "±", category: "Math"),
            SymbolItem(name: "plusminus", symbol: "±", category: "Math"),
            SymbolItem(name: "mp", symbol: "∓", category: "Math"),
            SymbolItem(name: "times", symbol: "×", category: "Math"),
            SymbolItem(name: "div", symbol: "÷", category: "Math"),
            SymbolItem(name: "cdot", symbol: "·", category: "Math"),
            SymbolItem(name: "deg", symbol: "°", category: "Math"),
            SymbolItem(name: "degree", symbol: "°", category: "Math"),

            // Comparisons & Relations
            SymbolItem(name: "approx", symbol: "≈", category: "Relations"),
            SymbolItem(name: "neq", symbol: "≠", category: "Relations"),
            SymbolItem(name: "ne", symbol: "≠", category: "Relations"),
            SymbolItem(name: "leq", symbol: "≤", category: "Relations"),
            SymbolItem(name: "le", symbol: "≤", category: "Relations"),
            SymbolItem(name: "geq", symbol: "≥", category: "Relations"),
            SymbolItem(name: "ge", symbol: "≥", category: "Relations"),
            SymbolItem(name: "ll", symbol: "≪", category: "Relations"),
            SymbolItem(name: "gg", symbol: "≫", category: "Relations"),
            SymbolItem(name: "equiv", symbol: "≡", category: "Relations"),
            SymbolItem(name: "sim", symbol: "∼", category: "Relations"),
            SymbolItem(name: "propto", symbol: "∝", category: "Relations"),

            // Logic & Set Theory
            SymbolItem(name: "in", symbol: "∈", category: "Logic"),
            SymbolItem(name: "notin", symbol: "∉", category: "Logic"),
            SymbolItem(name: "ni", symbol: "∋", category: "Logic"),
            SymbolItem(name: "subset", symbol: "⊂", category: "Logic"),
            SymbolItem(name: "supset", symbol: "⊃", category: "Logic"),
            SymbolItem(name: "subseteq", symbol: "⊆", category: "Logic"),
            SymbolItem(name: "supseteq", symbol: "⊇", category: "Logic"),
            SymbolItem(name: "cap", symbol: "∩", category: "Logic"),
            SymbolItem(name: "intersect", symbol: "∩", category: "Logic"),
            SymbolItem(name: "cup", symbol: "∪", category: "Logic"),
            SymbolItem(name: "union", symbol: "∪", category: "Logic"),
            SymbolItem(name: "emptyset", symbol: "∅", category: "Logic"),
            SymbolItem(name: "empty", symbol: "∅", category: "Logic"),
            SymbolItem(name: "forall", symbol: "∀", category: "Logic"),
            SymbolItem(name: "exists", symbol: "∃", category: "Logic"),
            SymbolItem(name: "nexists", symbol: "∄", category: "Logic"),
            SymbolItem(name: "therefore", symbol: "∴", category: "Logic"),
            SymbolItem(name: "because", symbol: "∵", category: "Logic"),
            SymbolItem(name: "land", symbol: "∧", category: "Logic"),
            SymbolItem(name: "and", symbol: "∧", category: "Logic"),
            SymbolItem(name: "lor", symbol: "∨", category: "Logic"),
            SymbolItem(name: "or", symbol: "∨", category: "Logic"),
            SymbolItem(name: "neg", symbol: "¬", category: "Logic"),
            SymbolItem(name: "not", symbol: "¬", category: "Logic"),

            // Arrows
            SymbolItem(name: "rarr", symbol: "→", category: "Arrows"),
            SymbolItem(name: "to", symbol: "→", category: "Arrows"),
            SymbolItem(name: "right", symbol: "→", category: "Arrows"),
            SymbolItem(name: "larr", symbol: "←", category: "Arrows"),
            SymbolItem(name: "left", symbol: "←", category: "Arrows"),
            SymbolItem(name: "uarr", symbol: "↑", category: "Arrows"),
            SymbolItem(name: "up", symbol: "↑", category: "Arrows"),
            SymbolItem(name: "darr", symbol: "↓", category: "Arrows"),
            SymbolItem(name: "down", symbol: "↓", category: "Arrows"),
            SymbolItem(name: "lrarr", symbol: "↔", category: "Arrows"),
            SymbolItem(name: "harr", symbol: "↔", category: "Arrows"),
            SymbolItem(name: "udarr", symbol: "↕", category: "Arrows"),
            SymbolItem(name: "varr", symbol: "↕", category: "Arrows"),
            SymbolItem(name: "implies", symbol: "⇒", category: "Arrows"),
            SymbolItem(name: "Rarr", symbol: "⇒", category: "Arrows"),
            SymbolItem(name: "iff", symbol: "⇔", category: "Arrows"),
            SymbolItem(name: "LRarr", symbol: "⇔", category: "Arrows"),
            SymbolItem(name: "mapsto", symbol: "↦", category: "Arrows"),

            // Special Symbols
            SymbolItem(name: "aleph", symbol: "ℵ", category: "Special"),
            SymbolItem(name: "hbar", symbol: "ℏ", category: "Special"),
            SymbolItem(name: "ell", symbol: "ℓ", category: "Special"),
            SymbolItem(name: "angle", symbol: "∠", category: "Special"),
            SymbolItem(name: "ang", symbol: "∡", category: "Special"),
            SymbolItem(name: "perp", symbol: "⊥", category: "Special"),
            SymbolItem(name: "dagger", symbol: "†", category: "Special"),
            SymbolItem(name: "ddagger", symbol: "‡", category: "Special"),
            SymbolItem(name: "heart", symbol: "♥", category: "Special"),
            SymbolItem(name: "check", symbol: "✓", category: "Special"),
            SymbolItem(name: "crossmark", symbol: "✗", category: "Special"),
        ]
    }
}
