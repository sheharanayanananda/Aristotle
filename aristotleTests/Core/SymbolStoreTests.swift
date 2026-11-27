//
//  SymbolStoreTests.swift
//  aristotleTests
//

import Testing
import Foundation
@testable import aristotle

struct SymbolStoreTests {

    @Test func testExactAndPrefixSearch() throws {
        let store = SymbolStore()

        let alphaResults = store.search(query: "alpha")
        #expect(!alphaResults.isEmpty)
        #expect(alphaResults.first?.symbol == "α")

        let alResults = store.search(query: "al")
        #expect(!alResults.isEmpty)
        #expect(alResults.first?.name.hasPrefix("al") == true)

        let sumResults = store.search(query: "sum")
        #expect(sumResults.first?.symbol == "∑")

        let intResults = store.search(query: "int")
        #expect(intResults.first?.symbol == "∫")

        let infResults = store.search(query: "infty")
        #expect(infResults.first?.symbol == "∞")

        let arrowResults = store.search(query: "rarr")
        #expect(arrowResults.first?.symbol == "→")
    }

    @Test func testCaseInsensitivityAndUppercaseGreek() throws {
        let store = SymbolStore()

        let upperAlpha = store.search(query: "Alpha")
        #expect(!upperAlpha.isEmpty)
        #expect(upperAlpha.first?.symbol == "Α")

        let lowerBeta = store.search(query: "BETA")
        #expect(!lowerBeta.isEmpty)
    }

    @Test func testCustomSymbolLifecycle() throws {
        let store = SymbolStore()
        let testName = "testshrug_\(UUID().uuidString.prefix(6))"
        let testSymbol = "¯\\_(ツ)_/¯"

        store.addCustomSymbol(name: testName, symbol: testSymbol, category: "Test")

        let searchResults = store.search(query: testName)
        #expect(!searchResults.isEmpty)
        #expect(searchResults.first?.symbol == testSymbol)

        if let addedItem = searchResults.first {
            store.deleteCustomSymbol(id: addedItem.id)
            let afterDelete = store.search(query: testName)
            #expect(afterDelete.isEmpty)
        }
    }

    @Test func testLimitBehavior() throws {
        let store = SymbolStore()
        let results = store.search(query: "a", limit: 9)
        #expect(results.count <= 9)
    }

    @Test func testEmptySearch() throws {
        let store = SymbolStore()
        #expect(store.search(query: "").isEmpty)
        #expect(store.search(query: "   ").isEmpty)
    }
}
