//
//  SymbolItem.swift
//  aristotle
//
//  Created by Aristotle.
//

import Foundation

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
