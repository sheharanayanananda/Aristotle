//
//  SymbolRowView.swift
//  Aristotle
//

import SwiftUI

struct SymbolRowView: View {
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
                        .foregroundStyle(isSelected ? .white : AcademiaTheme.textPrimary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(isSelected ? AcademiaTheme.accent : AcademiaTheme.surface.opacity(0.75))
                        )

                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AcademiaTheme.textPrimary)
                            .lineLimit(1)

                        Text(item.category)
                            .font(.system(size: 10))
                            .foregroundStyle(AcademiaTheme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    if isSelected {
                        Text("↵")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(AcademiaTheme.accent)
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
                    .foregroundStyle(isCopied ? Color.green : AcademiaTheme.textSecondary)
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
