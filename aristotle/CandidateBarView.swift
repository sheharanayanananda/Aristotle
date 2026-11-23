//
//  CandidateBarView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public struct CandidateBarView: View {
    public let query: String
    public let candidates: [SymbolItem]
    public let selectedIndex: Int

    public init(query: String = "", candidates: [SymbolItem], selectedIndex: Int = 0) {
        self.query = query
        self.candidates = candidates
        self.selectedIndex = selectedIndex
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Top Query Bar (shows what Aristotle is capturing)
            if !query.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "function")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.accentColor)

                    Text(query)
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color(nsColor: .labelColor))

                    Spacer()

                    Text("esc to cancel")
                        .font(.system(size: 10, weight: .regular))
                        .foregroundColor(Color(nsColor: .secondaryLabelColor))
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)
            }

            // Candidates row
            HStack(spacing: 8) {
                ForEach(Array(candidates.prefix(9).enumerated()), id: \.element.id) { index, item in
                    let isSelected = (index == selectedIndex)

                    VStack(spacing: 3) {
                        Text(item.symbol)
                            .font(.system(size: 22, weight: .medium, design: .serif))
                            .foregroundColor(isSelected ? .white : Color(nsColor: .labelColor))
                            .frame(minWidth: 32, minHeight: 28)

                        Text("\(index + 1)")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(isSelected ? Color.white.opacity(0.85) : Color(nsColor: .secondaryLabelColor))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? Color.accentColor.opacity(0.85) : Color.clear)
                    )
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            ZStack {
                VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 6)
        .padding(10) // padding for shadow bounds
    }
}

// AppKit VisualEffectBlur bridge
struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
