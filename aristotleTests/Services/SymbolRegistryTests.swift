//
//  aristotleTests.swift
//  aristotleTests
//
//  Created by Aristotle.
//

import Testing
import Foundation
@testable import aristotle

struct AristotleTests {

    @Test func testExactAndPrefixSearch() throws {
        let registry = SymbolRegistry()

        // Exact match
        let alphaResults = registry.search(query: "alpha")
        #expect(!alphaResults.isEmpty)
        #expect(alphaResults.first?.symbol == "α")

        // Prefix match
        let alResults = registry.search(query: "al")
        #expect(!alResults.isEmpty)
        #expect(alResults.first?.name.hasPrefix("al") == true)

        // Math symbols
        let sumResults = registry.search(query: "sum")
        #expect(sumResults.first?.symbol == "∑")

        let intResults = registry.search(query: "int")
        #expect(intResults.first?.symbol == "∫")

        let infResults = registry.search(query: "infty")
        #expect(infResults.first?.symbol == "∞")

        let arrowResults = registry.search(query: "rarr")
        #expect(arrowResults.first?.symbol == "→")
    }

    @Test func testCaseInsensitivityAndUppercaseGreek() throws {
        let registry = SymbolRegistry()

        let upperAlpha = registry.search(query: "Alpha")
        #expect(!upperAlpha.isEmpty)
        #expect(upperAlpha.first?.symbol == "Α")

        let lowerBeta = registry.search(query: "BETA")
        #expect(!lowerBeta.isEmpty)
    }

    @Test func testCustomSymbolLifecycle() throws {
        let registry = SymbolRegistry()
        let testName = "testshrug_\(UUID().uuidString.prefix(6))"
        let testSymbol = "¯\\_(ツ)_/¯"

        registry.addCustomSymbol(name: testName, symbol: testSymbol, category: "Test")

        let searchResults = registry.search(query: testName)
        #expect(!searchResults.isEmpty)
        #expect(searchResults.first?.symbol == testSymbol)

        if let addedItem = searchResults.first {
            registry.deleteCustomSymbol(id: addedItem.id)
            let afterDelete = registry.search(query: testName)
            #expect(afterDelete.isEmpty)
        }
    }

    @Test func testLimitBehavior() throws {
        let registry = SymbolRegistry()
        // Query that matches many symbols (e.g., 'a')
        let results = registry.search(query: "a", limit: 9)
        #expect(results.count <= 9)
    }

    @Test func testEmptySearch() throws {
        let registry = SymbolRegistry()
        let emptyResults = registry.search(query: "")
        #expect(emptyResults.isEmpty)

        let whitespaceResults = registry.search(query: "   ")
        #expect(whitespaceResults.isEmpty)
    }
}
