//
//  SymbolPaletteView.swift
//  Aristotle
//

import SwiftUI

public struct SymbolPaletteView: View {
    @Bindable public var viewModel: SymbolPaletteViewModel
    public let onSelect: ((Int) -> Void)?
    public let onCopy: ((Int) -> Void)?
    public let onCancel: (() -> Void)?

    @FocusState private var isSearchFocused: Bool
    @State private var copiedIndex: Int? = nil

    private let rowHeight: CGFloat = 40
    private let maxVisibleRows: Int = 6

    public init(
        viewModel: SymbolPaletteViewModel,
        onSelect: ((Int) -> Void)? = nil,
        onCopy: ((Int) -> Void)? = nil,
        onCancel: (() -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.onSelect = onSelect
        self.onCopy = onCopy
        self.onCancel = onCancel
    }

    private var listHeight: CGFloat {
        let visibleCount = min(viewModel.candidates.count, maxVisibleRows)
        return CGFloat(visibleCount) * rowHeight
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Top Interactive Search Field (draggable by header, clickable ESC)
            HStack(spacing: 8) {
                TextField("Search symbols...", text: $viewModel.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(AcademiaTheme.textPrimary)
                    .focused($isSearchFocused)

                Button(action: { onCancel?() }) {
                    Text("ESC")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(AcademiaTheme.textSecondary)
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
                    .onChanged { _ in
                        SymbolPalettePanel.shared.updateHeaderDrag()
                    }
                    .onEnded { _ in
                        SymbolPalettePanel.shared.endHeaderDrag()
                    }
            )

            Divider()
                .background(AcademiaTheme.border.opacity(0.5))

            // Scrollable Candidate List (6 visible rows max)
            if viewModel.candidates.isEmpty {
                HStack {
                    Spacer()
                    Text("No matching symbols")
                        .font(.system(size: 13))
                        .foregroundStyle(AcademiaTheme.textSecondary)
                    Spacer()
                }
                .frame(height: 52)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(spacing: 2) {
                            ForEach(Array(viewModel.candidates.enumerated()), id: \.element.id) { index, item in
                                SymbolRowView(
                                    item: item,
                                    isSelected: index == viewModel.selectedIndex,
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
                                .id(item.id)
                                .frame(height: rowHeight - 2)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 6)
                    }
                    .frame(height: listHeight + 12)
                    .onChange(of: viewModel.selectedIndex) { _, newIndex in
                        guard newIndex < viewModel.candidates.count else { return }
                        withAnimation(.easeOut(duration: 0.12)) {
                            proxy.scrollTo(viewModel.candidates[newIndex].id, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(width: 360)
        .background(.ultraThinMaterial)
        .background(AcademiaTheme.background.opacity(0.45))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AcademiaTheme.border.opacity(0.55), lineWidth: 0.9)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 6, x: 0, y: 2)
        .padding(10)
        .onChange(of: viewModel.query) { _, _ in
            viewModel.refreshCandidates()
        }
        .onChange(of: viewModel.openNonce) { _, _ in
            DispatchQueue.main.async {
                isSearchFocused = true
            }
        }
        .onChange(of: viewModel.candidates) { _, _ in
            DispatchQueue.main.async {
                SymbolPalettePanel.shared.updatePanelFrame()
            }
        }
    }
}
