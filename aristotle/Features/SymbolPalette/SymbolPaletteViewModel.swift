//
//  SymbolPaletteViewModel.swift
//  Aristotle
//

import Foundation
import Observation

@Observable
public final class SymbolPaletteViewModel {
    public var query: String = "" {
        didSet {
            if query != oldValue {
                refreshCandidates()
            }
        }
    }
    public private(set) var candidates: [SymbolItem] = []
    public var selectedIndex: Int = 0
    public private(set) var openNonce: Int = 0

    private let store: SymbolStore

    public init(store: SymbolStore = .shared) {
        self.store = store
    }

    public func reset() {
        query = ""
        selectedIndex = 0
        candidates = Array(store.allSymbols.prefix(50))
        openNonce += 1
    }

    public func refreshCandidates() {
        if query.isEmpty {
            candidates = Array(store.allSymbols.prefix(50))
        } else {
            candidates = store.search(query: query, limit: 50)
        }
        selectedIndex = 0
    }

    public func moveSelection(delta: Int) {
        guard !candidates.isEmpty else { return }
        let next = selectedIndex + delta
        if next >= 0 && next < candidates.count {
            selectedIndex = next
        }
    }
}
