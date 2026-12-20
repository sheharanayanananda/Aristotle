//
//  StatusAndAboutView.swift
//  Aristotle
//

import SwiftUI

public struct StatusAndAboutView: View {
    @State private var isAccessibilityGranted = AccessibilityService.isTrusted()

    public init() {}

    public var body: some View {
        VStack(spacing: 16) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)

            VStack(spacing: 6) {
                Text("ARISTOTLE")
                    .font(.custom("Lora", size: 32))
                    .fontWeight(.medium)
                    .tracking(4)

                Text("Write Beyond the Ordinary")
                    .font(.custom("Times New Roman", size: 16).italic())
                    .foregroundStyle(.secondary)
            }

            Divider()
                .frame(maxWidth: 460)
                .padding(.vertical, 8)

            HStack(spacing: 12) {
                Image(systemName: isAccessibilityGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(isAccessibilityGranted ? Color.green : Color.orange)
                    .font(.title2)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Accessibility Permission")
                        .font(.headline)
                    Text(isAccessibilityGranted ? "Granted. Ready to open anywhere with Option + Space" : "Permission required to detect Option + Space")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if !isAccessibilityGranted {
                    Button("Grant Permission") {
                        AccessibilityService.openSystemSettings()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Refresh") {
                        isAccessibilityGranted = AccessibilityService.isTrusted()
                    }
                }
            }
            .padding()
            .frame(maxWidth: 460)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.1)))

            Spacer()

            VStack(spacing: 4) {
                Text("v1.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 4) {
                    Text("Engineered by")
                        .foregroundStyle(.secondary)
                    if let url = URL(string: "https://shehara.dayzsolutions.com") {
                        Link("Thineth Shehara", destination: url)
                            .foregroundStyle(AcademiaTheme.accent)
                    }
                }
                .font(.caption)
            }
            .padding(.bottom, 4)
        }
        .padding(24)
        .onAppear {
            isAccessibilityGranted = AccessibilityService.isTrusted()
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Color.clear.frame(width: 1, height: 28)
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }
}
