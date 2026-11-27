//
//  CandidateBarView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI

public struct CandidateBarView: View {
    @ObservedObject public var state: PaletteState
    public let onSelect: ((Int) -> Void)?
    public let onCopy: ((Int) -> Void)?
    public let onCancel: (() -> Void)?

    @FocusState private var isSearchFocused: Bool
    @State private var copiedIndex: Int? = nil
    @State private var dragStartOrigin: NSPoint? = nil

    private let rowHeight: CGFloat = 40
    private let maxVisibleRows: Int = 6

    public init(
        state: PaletteState,
        onSelect: ((Int) -> Void)? = nil,
        onCopy: ((Int) -> Void)? = nil,
        onCancel: (() -> Void)? = nil
    ) {
        self.state = state
        self.onSelect = onSelect
        self.onCopy = onCopy
        self.onCancel = onCancel
    }

    private var listHeight: CGFloat {
        let visibleCount = min(state.candidates.count, maxVisibleRows)
        return CGFloat(visibleCount) * rowHeight
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Top Interactive Search Field (draggable by header, clickable ESC)
            HStack(spacing: 8) {
                TextField("Search symbols...", text: $state.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(AcademiaTheme.textPrimary)
                    .focused($isSearchFocused)

                Button(action: { onCancel?() }) {
                    Text("ESC")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(AcademiaTheme.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(AcademiaTheme.surface.opacity(0.6))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .stroke(AcademiaTheme.border.opacity(0.5), lineWidth: 0.6)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 4, coordinateSpace: .global)
                    .onChanged { value in
                        let panel = CandidatePanel.shared
                        if dragStartOrigin == nil {
                            dragStartOrigin = panel.frame.origin
                        }
                        if let start = dragStartOrigin {
                            let newOrigin = NSPoint(
                                x: start.x + value.translation.width,
                                y: start.y - value.translation.height
                            )
                            panel.setFrameOrigin(newOrigin)
                        }
                    }
                    .onEnded { _ in
                        dragStartOrigin = nil
                    }
            )

            Divider()
                .background(AcademiaTheme.border.opacity(0.5))

            // Scrollable Candidate List (6 visible rows max)
            if state.candidates.isEmpty {
                HStack {
                    Spacer()
                    Text("No matching symbols")
                        .font(.system(size: 13))
                        .foregroundColor(AcademiaTheme.textSecondary)
                    Spacer()
                }
                .frame(height: 52)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: true) {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(state.candidates.enumerated()), id: \.element.id) { index, item in
                                CandidateRowView(
                                    item: item,
                                    isSelected: index == state.selectedIndex,
                                    isCopied: copiedIndex == index,
                                    onSelect: { onSelect?(index) },
                                    onCopy: {
                                        onCopy?(index)
                                        copiedIndex = index
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                                            if copiedIndex == index {
                                                copiedIndex = nil
                                            }
                                        }
                                    }
                                )
                                .id(index)
                                .frame(height: rowHeight - 2)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 6)
                    }
                    .frame(height: listHeight + 12)
                    .onChange(of: state.selectedIndex) { _, newIndex in
                        withAnimation(.easeOut(duration: 0.12)) {
                            proxy.scrollTo(newIndex, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(width: 360)
        .background(
            ZStack {
                VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                AcademiaTheme.background.opacity(0.45)
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AcademiaTheme.border.opacity(0.55), lineWidth: 0.9)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 6, x: 0, y: 2)
        .padding(10)
        .onChange(of: state.openNonce) { _, _ in
            DispatchQueue.main.async {
                isSearchFocused = true
            }
        }
        .onChange(of: state.candidates.count) { _, _ in
            DispatchQueue.main.async {
                CandidatePanel.shared.updatePanelFrame()
            }
        }
    }
}

private struct CandidateRowView: View {
    let item: SymbolItem
    let isSelected: Bool
    let isCopied: Bool
    let onSelect: () -> Void
    let onCopy: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onSelect) {
                HStack(spacing: 10) {
                    Text(item.symbol)
                        .font(.system(size: 18, weight: .regular, design: .serif))
                        .foregroundColor(isSelected ? .white : AcademiaTheme.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(isSelected ? AcademiaTheme.accent : AcademiaTheme.surface.opacity(0.75))
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(AcademiaTheme.textPrimary)
                            .lineLimit(1)

                        Text(item.category)
                            .font(.system(size: 10))
                            .foregroundColor(AcademiaTheme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    if isSelected {
                        Text("↵")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(AcademiaTheme.accent)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(AcademiaTheme.accent.opacity(0.14))
                            )
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onCopy) {
                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(isCopied ? .green : AcademiaTheme.textSecondary)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(AcademiaTheme.surface.opacity(0.65))
                    )
            }
            .buttonStyle(.plain)
            .help("Copy symbol")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(
                    isSelected
                        ? AcademiaTheme.highlightSelection
                        : (isHovering ? AcademiaTheme.surface.opacity(0.45) : Color.clear)
                )
        )
        .onHover { hovering in
            isHovering = hovering
        }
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
