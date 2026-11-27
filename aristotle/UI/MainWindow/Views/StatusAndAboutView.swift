//
//  StatusAndAboutView.swift
//  aristotle
//
//  Created by Aristotle.
//

import SwiftUI
import ApplicationServices

public struct StatusAndAboutView: View {
    @State private var isAccessibilityGranted = AXIsProcessTrusted()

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
                    .foregroundColor(.secondary)
            }

            Divider()
                .frame(maxWidth: 460)
                .padding(.vertical, 8)

            HStack(spacing: 12) {
                Image(systemName: isAccessibilityGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(isAccessibilityGranted ? .green : .orange)
                    .font(.title2)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Accessibility Permission")
                        .font(.headline)
                    Text(isAccessibilityGranted ? "Granted. Ready to type anywhere" : "Permission required to detect Option + Space")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if !isAccessibilityGranted {
                    Button("Grant Permission") {
                        openAccessibilitySettings()
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Refresh") {
                        isAccessibilityGranted = AXIsProcessTrusted()
                    }
                }
            }
            .padding()
            .frame(maxWidth: 460)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.1)))

            HStack(spacing: 12) {
                Image(systemName: "keyboard")
                    .foregroundColor(.secondary)
                    .font(.title2)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text("macOS Keyboard Settings")
                        .font(.headline)
                    Text("Manage input sources, text replacements, and shortcuts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Open Keyboard Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.keyboard") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .frame(maxWidth: 460)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.1)))

            Spacer()
        }
        .padding(24)
        .onAppear {
            isAccessibilityGranted = AXIsProcessTrusted()
        }
    }

    private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
