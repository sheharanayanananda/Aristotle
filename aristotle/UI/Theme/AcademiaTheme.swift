//
//  AcademiaTheme.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI
import AppKit

public struct AcademiaTheme {
    // Dynamic Colors that adapt automatically to Light and Dark system appearance
    
    /// Background: Warm Parchment (#F0EEE6) in Light, Deep Charcoal Ink (#181816) in Dark
    public static let background = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.094, green: 0.094, blue: 0.086, alpha: 1.0) // #181816
            : NSColor(red: 0.941, green: 0.933, blue: 0.902, alpha: 1.0) // #F0EEE6
    }))

    /// Card / Surface: Cloud Paper (#FAF9F5) in Light, Warm Slate (#22211E) in Dark
    public static let surface = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.133, green: 0.129, blue: 0.118, alpha: 1.0) // #22211E
            : NSColor(red: 0.980, green: 0.976, blue: 0.961, alpha: 1.0) // #FAF9F5
    }))

    /// Primary Text: Charcoal Ink (#141413) in Light, Warm Cloud White (#F4F3EF) in Dark
    public static let textPrimary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.957, green: 0.953, blue: 0.937, alpha: 1.0) // #F4F3EF
            : NSColor(red: 0.078, green: 0.078, blue: 0.075, alpha: 1.0) // #141413
    }))

    /// Secondary Text: Warm Gray (#76746E) in Light, Soft Parchment Gray (#A6A49C) in Dark
    public static let textSecondary = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.651, green: 0.643, blue: 0.612, alpha: 1.0) // #A6A49C
            : NSColor(red: 0.463, green: 0.455, blue: 0.431, alpha: 1.0) // #76746E
    }))

    /// Border: Subtle Warm Divider (#DCDAD2) in Light, Deep Charcoal Border (#33322E) in Dark
    public static let border = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.200, green: 0.196, blue: 0.180, alpha: 1.0) // #33322E
            : NSColor(red: 0.863, green: 0.855, blue: 0.824, alpha: 1.0) // #DCDAD2
    }))

    /// Accent: Terracotta Rust (#D97757) in Light, Luminous Warm Terracotta (#E08263) in Dark
    public static let accent = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.878, green: 0.510, blue: 0.388, alpha: 1.0) // #E08263
            : NSColor(red: 0.851, green: 0.467, blue: 0.341, alpha: 1.0) // #D97757
    }))

    /// Selection / Hover highlight tint
    public static let highlightSelection = Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0.878, green: 0.510, blue: 0.388, alpha: 0.22)
            : NSColor(red: 0.851, green: 0.467, blue: 0.341, alpha: 0.16)
    }))
}
