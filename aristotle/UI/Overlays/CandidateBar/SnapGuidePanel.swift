//
//  SnapGuidePanel.swift
//  aristotle
//
//  Created by Aristotle.
//

import Cocoa
import Combine
import SwiftUI

public struct SnapGuideState: Equatable {
    public var snappedX: CGFloat? = nil
    public var snappedY: CGFloat? = nil
    public var screenFrame: NSRect = .zero
}

public final class SnapGuideObservable: ObservableObject {
    @Published public var state = SnapGuideState()
}

public final class SnapGuidePanel: NSPanel {
    public static let shared = SnapGuidePanel()

    private let observable = SnapGuideObservable()
    private var hostingView: NSHostingView<SnapGuideView>?

    private init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 1440, height: 900),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )

        self.level = .floating
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.ignoresMouseEvents = true
        self.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]

        let view = SnapGuideView(observable: observable)
        let hosting = NSHostingView(rootView: view)
        self.contentView = hosting
        self.hostingView = hosting
    }

    public func show(on visibleFrame: NSRect, snappedX: CGFloat?, snappedY: CGFloat?) {
        observable.state = SnapGuideState(
            snappedX: snappedX,
            snappedY: snappedY,
            screenFrame: visibleFrame
        )
        if self.frame != visibleFrame {
            self.setFrame(visibleFrame, display: true)
        }
        self.orderFront(nil)
    }

    public func hide() {
        self.orderOut(nil)
    }
}

private struct SnapGuideView: View {
    @ObservedObject var observable: SnapGuideObservable

    var body: some View {
        let frame = observable.state.screenFrame
        let width = frame.width
        let height = frame.height

        Canvas { context, size in
            guard width > 0 && height > 0 else { return }

            let margin: CGFloat = 24
            let centerX = width / 2
            let centerY = height / 2
            let upperThirdY = height * 0.22

            // Reference vertical lines (X in AppKit coordinates relative to visibleFrame.minX)
            let vLines: [(appKitX: CGFloat, localX: CGFloat)] = [
                (frame.minX + margin, margin),
                (frame.midX, centerX),
                (frame.maxX - margin, width - margin)
            ]

            // Reference horizontal lines (Y in AppKit coordinates, converted to SwiftUI top-down localY)
            let upperThirdAppKitY = frame.maxY - upperThirdY
            let hLines: [(appKitY: CGFloat, localY: CGFloat)] = [
                (frame.maxY - margin, margin),
                (upperThirdAppKitY, upperThirdY),
                (frame.midY, centerY),
                (frame.minY + margin, height - margin)
            ]

            let dashStyle = StrokeStyle(lineWidth: 1, dash: [5, 5])
            let activeStyle = StrokeStyle(lineWidth: 1.5)

            for line in vLines {
                let isSnapped = observable.state.snappedX.map { abs($0 - line.appKitX) < 1.5 } ?? false
                var path = Path()
                path.move(to: CGPoint(x: line.localX, y: 0))
                path.addLine(to: CGPoint(x: line.localX, y: size.height))
                context.stroke(
                    path,
                    with: .color(AcademiaTheme.accent.opacity(isSnapped ? 0.85 : 0.22)),
                    style: isSnapped ? activeStyle : dashStyle
                )
            }

            for line in hLines {
                let isSnapped = observable.state.snappedY.map { abs($0 - line.appKitY) < 1.5 } ?? false
                var path = Path()
                path.move(to: CGPoint(x: 0, y: line.localY))
                path.addLine(to: CGPoint(x: size.width, y: line.localY))
                context.stroke(
                    path,
                    with: .color(AcademiaTheme.accent.opacity(isSnapped ? 0.85 : 0.22)),
                    style: isSnapped ? activeStyle : dashStyle
                )
            }
        }
        .frame(width: max(width, 1), height: max(height, 1))
    }
}
