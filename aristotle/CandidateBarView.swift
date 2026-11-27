//
//  CandidateBarView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public struct CandidateBarView: View {
    public let candidates: [SymbolItem]
    public let selectedIndex: Int
    public let onSelect: ((Int) -> Void)?

    public init(candidates: [SymbolItem], selectedIndex: Int = 0, onSelect: ((Int) -> Void)? = nil) {
        self.candidates = candidates
        self.selectedIndex = selectedIndex
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(candidates.prefix(9).enumerated()), id: \.element.id) { index, item in
                let isSelected = (index == selectedIndex)

                VStack(spacing: 2) {
                    Text(item.symbol)
                        .font(.system(size: 24, weight: .regular, design: .serif))
                        .foregroundColor(isSelected ? .white : Color(nsColor: .labelColor))
                        .frame(minWidth: 36, minHeight: 30)

                    Text("\(index + 1)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(isSelected ? Color.white.opacity(0.9) : Color(nsColor: .secondaryLabelColor))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isSelected ? Color.accentColor : Color.clear)
                )
                .contentShape(Rectangle())
                .onTapGesture {
                    onSelect?(index)
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(
            ZStack {
                VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(0.35), radius: 10, x: 0, y: 5)
        .padding(6)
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
