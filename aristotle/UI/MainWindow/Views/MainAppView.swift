//
//  MainAppView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public enum NavigationSection: String, CaseIterable, Identifiable {
    case characters = "Characters"
    case preferences = "Preferences"
    case status = "Status & About"

    public var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .characters: return "character.book.closed"
        case .preferences: return "gearshape"
        case .status: return "info.circle"
        }
    }
}

public struct MainAppView: View {
    @State private var selectedSection: NavigationSection? = .characters

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(NavigationSection.allCases, selection: $selectedSection) { section in
                Label(section.rawValue, systemImage: section.systemImage)
                    .tag(section)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
            .listStyle(.sidebar)
        } detail: {
            Group {
                switch selectedSection ?? .characters {
                case .characters:
                    CharactersView()
                case .preferences:
                    PreferencesView()
                case .status:
                    StatusAndAboutView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 700, minHeight: 460)
    }
}
