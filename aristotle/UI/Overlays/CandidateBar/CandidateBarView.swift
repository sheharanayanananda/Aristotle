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
        HStack(spacing: 2) {
            ForEach(Array(candidates.prefix(9).enumerated()), id: \.element.id) { index, item in
                let isSelected = (index == selectedIndex)

                Button(action: {
                    onSelect?(index)
                }) {
                    VStack(spacing: 1) {
                        Text(item.symbol)
                            .font(.system(size: 20, weight: .regular, design: .serif))
                            .foregroundColor(isSelected ? .white : AcademiaTheme.textPrimary)
                            .frame(minWidth: 28, minHeight: 24)

                        Text("\(index + 1)")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(isSelected ? Color.white.opacity(0.9) : AcademiaTheme.textSecondary)
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isSelected ? AcademiaTheme.accent : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 3)
        .background(
            ZStack {
                VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(AcademiaTheme.border.opacity(0.35), lineWidth: 0.8)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .shadow(color: Color.black.opacity(0.22), radius: 8, x: 0, y: 3)
        .padding(3)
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
